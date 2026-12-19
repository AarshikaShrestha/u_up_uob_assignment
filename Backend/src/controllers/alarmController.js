const { run, get, all } = require('../database/db');

// Get all alarms for logged-in user
const getAlarms = async (req, res) => {
  try {
    const alarms = await all(
      'SELECT * FROM alarms WHERE user_id = ? ORDER BY time ASC',
      [req.user.id]
    );
    return res.json({ success: true, alarms });
  } catch (error) {
    console.error('getAlarms error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

// Create a new alarm
const createAlarm = async (req, res) => {
  try {
    const {
      time,
      label,
      is_enabled = 1,
      repeat_days = 'Mon,Tue,Wed,Thu,Fri',
      sound = 'Cheerful Morning',
      volume = 0.85,
      vibrate = 1,
      challenge_type = 'math',
      difficulty = 'Medium',
      snooze_limit = 3,
      snooze_duration_minutes = 5
    } = req.body;

    if (!time) {
      return res.status(400).json({ success: false, message: 'Alarm time is required' });
    }

    const result = await run(
      `INSERT INTO alarms (
        user_id, time, label, is_enabled, repeat_days, sound, volume, vibrate,
        challenge_type, difficulty, snooze_limit, snooze_duration_minutes
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        req.user.id,
        time,
        label || 'Alarm',
        is_enabled ? 1 : 0,
        repeat_days,
        sound,
        volume,
        vibrate ? 1 : 0,
        challenge_type,
        difficulty,
        snooze_limit,
        snooze_duration_minutes
      ]
    );

    const newAlarm = await get('SELECT * FROM alarms WHERE id = ?', [result.lastID]);

    return res.status(201).json({
      success: true,
      message: 'Alarm created successfully',
      alarm: newAlarm
    });
  } catch (error) {
    console.error('createAlarm error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

// Update an existing alarm
const updateAlarm = async (req, res) => {
  try {
    const { id } = req.params;
    const alarm = await get('SELECT * FROM alarms WHERE id = ? AND user_id = ?', [id, req.user.id]);
    if (!alarm) {
      return res.status(404).json({ success: false, message: 'Alarm not found' });
    }

    const {
      time = alarm.time,
      label = alarm.label,
      is_enabled = alarm.is_enabled,
      repeat_days = alarm.repeat_days,
      sound = alarm.sound,
      volume = alarm.volume,
      vibrate = alarm.vibrate,
      challenge_type = alarm.challenge_type,
      difficulty = alarm.difficulty,
      snooze_limit = alarm.snooze_limit,
      snooze_duration_minutes = alarm.snooze_duration_minutes
    } = req.body;

    await run(
      `UPDATE alarms SET
        time = ?, label = ?, is_enabled = ?, repeat_days = ?,
        sound = ?, volume = ?, vibrate = ?, challenge_type = ?,
        difficulty = ?, snooze_limit = ?, snooze_duration_minutes = ?,
        updated_at = CURRENT_TIMESTAMP
       WHERE id = ? AND user_id = ?`,
      [
        time,
        label,
        is_enabled ? 1 : 0,
        repeat_days,
        sound,
        volume,
        vibrate ? 1 : 0,
        challenge_type,
        difficulty,
        snooze_limit,
        snooze_duration_minutes,
        id,
        req.user.id
      ]
    );

    const updatedAlarm = await get('SELECT * FROM alarms WHERE id = ?', [id]);

    return res.json({
      success: true,
      message: 'Alarm updated successfully',
      alarm: updatedAlarm
    });
  } catch (error) {
    console.error('updateAlarm error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

// Toggle alarm enabled/disabled
const toggleAlarm = async (req, res) => {
  try {
    const { id } = req.params;
    const alarm = await get('SELECT * FROM alarms WHERE id = ? AND user_id = ?', [id, req.user.id]);
    if (!alarm) {
      return res.status(404).json({ success: false, message: 'Alarm not found' });
    }

    const newStatus = alarm.is_enabled === 1 ? 0 : 1;
    await run(
      'UPDATE alarms SET is_enabled = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?',
      [newStatus, id, req.user.id]
    );

    return res.json({
      success: true,
      message: `Alarm ${newStatus === 1 ? 'enabled' : 'disabled'}`,
      is_enabled: newStatus
    });
  } catch (error) {
    console.error('toggleAlarm error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

// Delete alarm
const deleteAlarm = async (req, res) => {
  try {
    const { id } = req.params;
    const alarm = await get('SELECT * FROM alarms WHERE id = ? AND user_id = ?', [id, req.user.id]);
    if (!alarm) {
      return res.status(404).json({ success: false, message: 'Alarm not found' });
    }

    await run('DELETE FROM alarms WHERE id = ? AND user_id = ?', [id, req.user.id]);

    return res.json({
      success: true,
      message: 'Alarm deleted successfully'
    });
  } catch (error) {
    console.error('deleteAlarm error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

module.exports = {
  getAlarms,
  createAlarm,
  updateAlarm,
  toggleAlarm,
  deleteAlarm
};
