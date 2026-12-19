const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { run, get, all } = require('../database/db');
const { JWT_SECRET } = require('../middleware/auth');

const register = async (req, res) => {
  try {
    const { name, email, password } = req.body;

    if (!name || !email || !password) {
      return res.status(400).json({ success: false, message: 'Name, email and password are required' });
    }

    const existingUser = await get('SELECT id FROM users WHERE email = ?', [email]);
    if (existingUser) {
      return res.status(400).json({ success: false, message: 'Email is already registered' });
    }

    const passwordHash = await bcrypt.hash(password, 10);
    const result = await run(
      `INSERT INTO users (name, email, password_hash, streak, best_streak, xp, level)
       VALUES (?, ?, ?, 0, 0, 0, 1)`,
      [name, email, passwordHash]
    );

    const userId = result.lastID;

    // Create default settings
    await run(
      `INSERT INTO user_settings (user_id, default_sound, vibration_enabled, default_snooze_limit, default_difficulty, dark_mode, bedtime_reminder, language)
       VALUES (?, 'Cheerful Morning', 1, 3, 'Medium', 1, '22:30', 'en')`,
      [userId]
    );

    const token = jwt.sign({ id: userId, email, name }, JWT_SECRET, { expiresIn: '30d' });

    const newUser = await get('SELECT id, name, email, streak, best_streak, xp, level, created_at FROM users WHERE id = ?', [userId]);

    return res.status(201).json({
      success: true,
      message: 'Registration successful',
      token,
      user: newUser
    });
  } catch (error) {
    console.error('Registration error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

const login = async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({ success: false, message: 'Email and password are required' });
    }

    const user = await get('SELECT * FROM users WHERE email = ?', [email]);
    if (!user) {
      return res.status(401).json({ success: false, message: 'Invalid email or password' });
    }

    const isMatch = await bcrypt.compare(password, user.password_hash);
    if (!isMatch) {
      return res.status(401).json({ success: false, message: 'Invalid email or password' });
    }

    const token = jwt.sign({ id: user.id, email: user.email, name: user.name }, JWT_SECRET, { expiresIn: '30d' });

    delete user.password_hash;

    return res.json({
      success: true,
      message: 'Login successful',
      token,
      user
    });
  } catch (error) {
    console.error('Login error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

const getMe = async (req, res) => {
  try {
    const user = await get('SELECT id, name, email, streak, best_streak, xp, level, created_at FROM users WHERE id = ?', [req.user.id]);
    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }

    const settings = await get('SELECT * FROM user_settings WHERE user_id = ?', [req.user.id]);
    const badges = await all('SELECT * FROM user_badges WHERE user_id = ? ORDER BY unlocked_at DESC', [req.user.id]);

    return res.json({
      success: true,
      user,
      settings: settings || {},
      badges: badges || []
    });
  } catch (error) {
    console.error('getMe error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

const updateSettings = async (req, res) => {
  try {
    const { default_sound, vibration_enabled, default_snooze_limit, default_difficulty, dark_mode, bedtime_reminder, language } = req.body;

    await run(
      `UPDATE user_settings
       SET default_sound = COALESCE(?, default_sound),
           vibration_enabled = COALESCE(?, vibration_enabled),
           default_snooze_limit = COALESCE(?, default_snooze_limit),
           default_difficulty = COALESCE(?, default_difficulty),
           dark_mode = COALESCE(?, dark_mode),
           bedtime_reminder = COALESCE(?, bedtime_reminder),
           language = COALESCE(?, language)
       WHERE user_id = ?`,
      [default_sound, vibration_enabled, default_snooze_limit, default_difficulty, dark_mode, bedtime_reminder, language, req.user.id]
    );

    const updatedSettings = await get('SELECT * FROM user_settings WHERE user_id = ?', [req.user.id]);

    return res.json({
      success: true,
      message: 'Settings updated successfully',
      settings: updatedSettings
    });
  } catch (error) {
    console.error('updateSettings error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

module.exports = {
  register,
  login,
  getMe,
  updateSettings
};
