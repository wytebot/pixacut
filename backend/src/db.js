import pg from 'pg';
const { Pool } = pg;
export const pool = new Pool({connectionString: process.env.DATABASE_URL, ssl: process.env.PGSSL === 'true' ? {rejectUnauthorized: true} : undefined, max: 12, idleTimeoutMillis: 30000});
// Runs every migrations/*.sql file once, in name order, and records it. 001 is idempotent, so databases
// created before this tracking table existed simply record it on first run.
export async function migrate(){
  const fs=await import('node:fs/promises');
  const dir=new URL('../migrations/',import.meta.url);
  const files=(await fs.readdir(dir)).filter(f=>/^\d+_.+\.sql$/.test(f)).sort();
  const client=await pool.connect();
  try{
    await client.query('SELECT pg_advisory_lock(7240001)');
    await client.query('CREATE TABLE IF NOT EXISTS pixcut_schema_migrations(name TEXT PRIMARY KEY, applied_at TIMESTAMPTZ NOT NULL DEFAULT now())');
    for(const f of files){
      const done=await client.query('SELECT 1 FROM pixcut_schema_migrations WHERE name=$1',[f]);
      if(done.rowCount)continue;
      const sql=await fs.readFile(new URL(f,dir),'utf8');
      await client.query('BEGIN');
      try{await client.query(sql);await client.query('INSERT INTO pixcut_schema_migrations(name) VALUES($1)',[f]);await client.query('COMMIT');}
      catch(e){await client.query('ROLLBACK').catch(()=>{});throw e;}
    }
  }finally{await client.query('SELECT pg_advisory_unlock(7240001)').catch(()=>{});client.release();}
}
