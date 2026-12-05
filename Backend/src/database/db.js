const mysql = require('mysql2/promise');

const dbConfig = {
  host: process.env.DB_HOST || 'localhost',
  port: parseInt(process.env.DB_PORT || '3306', 10),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'u_up_db',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
  dateStrings: true, // Return DATE and DATETIME as string formatted values
  decimalNumbers: true
};

let pool = null;

const getPool = () => {
  if (!pool) {
    pool = mysql.createPool(dbConfig);
  }
  return pool;
};

// Helper for INSERT / UPDATE / DELETE queries
const run = async (sql, params = []) => {
  const p = getPool();
  const [result] = await p.query(sql, params);
  return {
    lastID: result.insertId,
    insertId: result.insertId,
    changes: result.affectedRows,
    affectedRows: result.affectedRows
  };
};

// Helper for SELECT single row query
const get = async (sql, params = []) => {
  const p = getPool();
  const [rows] = await p.query(sql, params);
  return (rows && rows.length > 0) ? rows[0] : null;
};

// Helper for SELECT multiple rows query
const all = async (sql, params = []) => {
  const p = getPool();
  const [rows] = await p.query(sql, params);
  return rows || [];
};

// Ensure database exists before table creation
const ensureDatabase = async () => {
  const { host, port, user, password, database } = dbConfig;
  try {
    const tempConn = await mysql.createConnection({ host, port, user, password });
    await tempConn.query(`CREATE DATABASE IF NOT EXISTS \`${database}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`);
    await tempConn.end();
  } catch (err) {
    console.warn(`Could not auto-create database "${database}" (might already exist or user lacks permission):`, err.message);
  }
};

// Initialize schema
const initSchema = async () => {
  await ensureDatabase();
  const p = getPool();

  try {
    const conn = await p.getConnection();
    conn.release();
    console.log(`Connected to MySQL database "${dbConfig.database}" at ${dbConfig.host}:${dbConfig.port}`);
  } catch (err) {
    console.error(`Error connecting to MySQL database:`, err.message);
    throw err;
  }

  // Users table
  await p.query(`
    CREATE TABLE IF NOT EXISTS users (
      id INT AUTO_INCREMENT PRIMARY KEY,
      name VARCHAR(255) NOT NULL,
      email VARCHAR(255) NOT NULL UNIQUE,
      password_hash VARCHAR(255) NOT NULL,
      streak INT DEFAULT 0,
      best_streak INT DEFAULT 0,
      xp INT DEFAULT 0,
      level INT DEFAULT 1,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `);

  // Alarms table
  await p.query(`
    CREATE TABLE IF NOT EXISTS alarms (
      id INT AUTO_INCREMENT PRIMARY KEY,
      user_id INT NOT NULL,
      time VARCHAR(50) NOT NULL,
      label VARCHAR(255) NOT NULL,
      is_enabled TINYINT(1) DEFAULT 1,
      repeat_days VARCHAR(100) NOT NULL DEFAULT 'Mon,Tue,Wed,Thu,Fri',
      sound VARCHAR(100) DEFAULT 'Cheerful Morning',
      volume DOUBLE DEFAULT 0.85,
      vibrate TINYINT(1) DEFAULT 1,
      challenge_type VARCHAR(50) NOT NULL DEFAULT 'math',
      difficulty VARCHAR(50) DEFAULT 'Medium',
      snooze_limit INT DEFAULT 3,
      snooze_duration_minutes INT DEFAULT 5,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `);

  // Alarm History table
  await p.query(`
    CREATE TABLE IF NOT EXISTS alarm_history (
      id INT AUTO_INCREMENT PRIMARY KEY,
      user_id INT NOT NULL,
      alarm_id INT NULL,
      completed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      alarm_time VARCHAR(50) NOT NULL,
      alarm_label VARCHAR(255) NOT NULL,
      challenge_type VARCHAR(50) NOT NULL,
      difficulty VARCHAR(50) NOT NULL,
      time_taken_seconds INT NOT NULL,
      accuracy_percent INT DEFAULT 100,
      snooze_count INT DEFAULT 0,
      status VARCHAR(50) DEFAULT 'Completed',
      xp_earned INT DEFAULT 40,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (alarm_id) REFERENCES alarms(id) ON DELETE SET NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `);

  // Achievements / Badges table
  await p.query(`
    CREATE TABLE IF NOT EXISTS user_badges (
      id INT AUTO_INCREMENT PRIMARY KEY,
      user_id INT NOT NULL,
      badge_key VARCHAR(100) NOT NULL,
      badge_name VARCHAR(100) NOT NULL,
      description VARCHAR(255) NOT NULL,
      icon VARCHAR(50) NOT NULL,
      unlocked_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
      UNIQUE KEY unique_user_badge (user_id, badge_key)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `);

  // User Settings table
  await p.query(`
    CREATE TABLE IF NOT EXISTS user_settings (
      id INT AUTO_INCREMENT PRIMARY KEY,
      user_id INT NOT NULL UNIQUE,
      default_sound VARCHAR(100) DEFAULT 'Cheerful Morning',
      vibration_enabled TINYINT(1) DEFAULT 1,
      default_snooze_limit INT DEFAULT 3,
      default_difficulty VARCHAR(50) DEFAULT 'Medium',
      dark_mode TINYINT(1) DEFAULT 1,
      bedtime_reminder VARCHAR(50) DEFAULT '22:30',
      bedtime_reminder_enabled TINYINT(1) DEFAULT 1,
      language VARCHAR(20) DEFAULT 'en',
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  `);

  console.log('MySQL Schema initialized successfully.');
};

module.exports = {
  getPool,
  db: getPool,
  run,
  get,
  all,
  initSchema
};
