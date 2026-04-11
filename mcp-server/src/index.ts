import { Server } from "@modelcontextprotocol/sdk/server/index.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import {
  CallToolRequestSchema,
  ListToolsRequestSchema,
} from "@modelcontextprotocol/sdk/types.js";
import pg from "pg";
import fs from "fs";
import path from "path";

const { Pool } = pg;

// Connection string via argv[2] ou DATABASE_URL
const connectionString = process.argv[2] ?? process.env.DATABASE_URL;
if (!connectionString) {
  console.error(
    "Erro: connection string nao fornecida. Use: node dist/index.js <connection_string> ou defina DATABASE_URL"
  );
  process.exit(1);
}

const pool = new Pool({ connectionString, max: 5 });

// Diretorio de migrations relativo ao cwd de quem chama o server
const MIGRATIONS_DIR = path.resolve(process.cwd(), "migrations");

// Escapa identificadores PostgreSQL para prevenir SQL injection
function quoteIdentifier(identifier: string): string {
  return '"' + identifier.replace(/"/g, '""') + '"';
}

// Garante que a tabela _migrations existe
async function ensureMigrationsTable(): Promise<void> {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS _migrations (
      id SERIAL PRIMARY KEY,
      name TEXT NOT NULL UNIQUE,
      applied_at TIMESTAMPTZ DEFAULT NOW()
    );
  `);
}

// Retorna lista de arquivos de migration ordenados
function getMigrationFiles(): string[] {
  if (!fs.existsSync(MIGRATIONS_DIR)) return [];
  return fs
    .readdirSync(MIGRATIONS_DIR)
    .filter((f) => f.endsWith(".sql"))
    .sort();
}

// Le secao UP ou DOWN de um arquivo de migration
function parseMigrationSection(content: string, section: "UP" | "DOWN"): string {
  const marker = `-- ${section}`;
  const idx = content.indexOf(marker);
  if (idx === -1) return "";
  const after = content.slice(idx + marker.length);
  const nextMarker = section === "UP" ? "-- DOWN" : null;
  if (nextMarker) {
    const endIdx = after.indexOf(nextMarker);
    return endIdx !== -1 ? after.slice(0, endIdx).trim() : after.trim();
  }
  return after.trim();
}

const server = new Server(
  { name: "pg-writer", version: "1.0.0" },
  { capabilities: { tools: {} } }
);

server.setRequestHandler(ListToolsRequestSchema, async () => ({
  tools: [
    {
      name: "pg_execute",
      description: "Executa SQL no PostgreSQL (INSERT, UPDATE, DELETE, CREATE TABLE, ALTER TABLE, DROP, etc)",
      inputSchema: {
        type: "object",
        properties: {
          sql: { type: "string", description: "Query SQL a executar" },
          params: {
            type: "array",
            items: {},
            description: "Parametros para prepared statement (previne SQL injection)",
          },
        },
        required: ["sql"],
      },
    },
    {
      name: "pg_migrate",
      description: "Gerencia migrations SQL no projeto",
      inputSchema: {
        type: "object",
        properties: {
          action: {
            type: "string",
            enum: ["create", "run", "status", "rollback"],
            description: "Acao a executar",
          },
          name: { type: "string", description: "Nome da migration (para create)" },
          sql_up: { type: "string", description: "SQL de aplicacao (para create)" },
          sql_down: { type: "string", description: "SQL de rollback (para create)" },
        },
        required: ["action"],
      },
    },
    {
      name: "pg_seed",
      description: "Insere dados em batch numa tabela PostgreSQL",
      inputSchema: {
        type: "object",
        properties: {
          table: { type: "string", description: "Nome da tabela" },
          data: {
            type: "array",
            items: { type: "object" },
            description: "Array de objetos a inserir",
          },
        },
        required: ["table", "data"],
      },
    },
  ],
}));

server.setRequestHandler(CallToolRequestSchema, async (request) => {
  const { name, arguments: args } = request.params;

  if (name === "pg_execute") {
    const { sql, params } = args as { sql: string; params?: unknown[] };
    const result = await pool.query(sql, params);
    return {
      content: [
        {
          type: "text",
          text: JSON.stringify({ rowCount: result.rowCount, rows: result.rows }),
        },
      ],
    };
  }

  if (name === "pg_migrate") {
    const { action, name: migName, sql_up, sql_down } = args as {
      action: string;
      name?: string;
      sql_up?: string;
      sql_down?: string;
    };

    if (action === "create") {
      if (!migName) throw new Error("Parametro 'name' obrigatorio para action=create");
      if (!fs.existsSync(MIGRATIONS_DIR)) fs.mkdirSync(MIGRATIONS_DIR, { recursive: true });
      const timestamp = new Date()
        .toISOString()
        .replace(/[-T:]/g, "")
        .slice(0, 14);
      const filename = `${timestamp}_${migName}.sql`;
      const filepath = path.join(MIGRATIONS_DIR, filename);
      const content = `-- UP\n${sql_up ?? ""}\n\n-- DOWN\n${sql_down ?? ""}\n`;
      fs.writeFileSync(filepath, content, "utf-8");
      return { content: [{ type: "text", text: JSON.stringify({ created: filename }) }] };
    }

    if (action === "run") {
      await ensureMigrationsTable();
      const applied = await pool.query<{ name: string }>("SELECT name FROM _migrations");
      const appliedNames = new Set(applied.rows.map((r) => r.name));
      const files = getMigrationFiles().filter((f) => !appliedNames.has(f));
      const ran: string[] = [];
      for (const file of files) {
        const sql = parseMigrationSection(
          fs.readFileSync(path.join(MIGRATIONS_DIR, file), "utf-8"),
          "UP"
        );
        if (sql) await pool.query(sql);
        await pool.query("INSERT INTO _migrations (name) VALUES ($1)", [file]);
        ran.push(file);
      }
      return { content: [{ type: "text", text: JSON.stringify({ ran }) }] };
    }

    if (action === "status") {
      await ensureMigrationsTable();
      const applied = await pool.query<{ name: string }>("SELECT name FROM _migrations ORDER BY applied_at");
      const appliedNames = new Set(applied.rows.map((r) => r.name));
      const files = getMigrationFiles();
      const status = files.map((f) => ({ name: f, status: appliedNames.has(f) ? "applied" : "pending" }));
      const missing = [...appliedNames].filter((n) => !files.includes(n)).map((n) => ({ name: n, status: "missing_file" }));
      return { content: [{ type: "text", text: JSON.stringify({ migrations: [...status, ...missing] }) }] };
    }

    if (action === "rollback") {
      await ensureMigrationsTable();
      const last = await pool.query<{ name: string }>(
        "SELECT name FROM _migrations ORDER BY applied_at DESC LIMIT 1"
      );
      if (last.rows.length === 0) {
        return { content: [{ type: "text", text: JSON.stringify({ message: "Nenhuma migration aplicada" }) }] };
      }
      const lastName = last.rows[0].name;
      const filepath = path.join(MIGRATIONS_DIR, lastName);
      if (fs.existsSync(filepath)) {
        const sql = parseMigrationSection(fs.readFileSync(filepath, "utf-8"), "DOWN");
        if (sql) await pool.query(sql);
      }
      await pool.query("DELETE FROM _migrations WHERE name = $1", [lastName]);
      return { content: [{ type: "text", text: JSON.stringify({ rolledBack: lastName }) }] };
    }

    throw new Error(`Action desconhecida: ${action}`);
  }

  if (name === "pg_seed") {
    const { table, data } = args as { table: string; data: Record<string, unknown>[] };
    if (!data || data.length === 0) {
      return { content: [{ type: "text", text: JSON.stringify({ rowCount: 0 }) }] };
    }
    const columns = Object.keys(data[0]);
    let totalRowCount = 0;
    for (const row of data) {
      const values = columns.map((c) => row[c]);
      const placeholders = columns.map((_, i) => `$${i + 1}`).join(", ");
      const sql = `INSERT INTO ${quoteIdentifier(table)} (${columns.map(quoteIdentifier).join(", ")}) VALUES (${placeholders})`;
      const result = await pool.query(sql, values);
      totalRowCount += result.rowCount ?? 0;
    }
    return { content: [{ type: "text", text: JSON.stringify({ rowCount: totalRowCount }) }] };
  }

  throw new Error(`Tool desconhecida: ${name}`);
});

// Graceful shutdown
async function shutdown(): Promise<void> {
  await pool.end();
  process.exit(0);
}

process.on("SIGTERM", shutdown);
process.on("SIGINT", shutdown);

// Inicia o server
const transport = new StdioServerTransport();
await server.connect(transport);
