// test-db.js
const { Pool } = require('pg');

const pool = new Pool({
  user: 'postgres',
  host: 'localhost',
  database: 'MAXIM',        // Your database name
  password: 'sama123',      // Your password
  port: 5432,
});

async function runTest() {
  console.log("🚀 Starting database connection test...");
  
  try {
    const res = await pool.query('SELECT version()');
    console.log("✅ Connection Successful!");
    console.log("📍 PostgreSQL Version:", res.rows[0].version);

    console.log("\n🔍 Checking 'users' table structure...");
    const tableCheck = await pool.query(`
      SELECT column_name, data_type 
      FROM information_schema.columns 
      WHERE table_name = 'users'
    `);

    if (tableCheck.rows.length > 0) {
      console.log("✅ 'users' table found with the following columns:");
      tableCheck.rows.forEach(row => {
        console.log(`   - ${row.column_name} (${row.data_type})`);
      });
    } else {
      console.log("❌ Error: 'users' table not found in database 'MAXIM'.");
    }

  } catch (err) {
    console.error("❌ Database Test Failed:");
    console.error(err.message);
  } finally {
    await pool.end();
    console.log("\n🏁 Test completed.");
  }
}

runTest();