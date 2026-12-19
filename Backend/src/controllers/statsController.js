const { run, get, all } = require('../database/db');

// Helper to calculate difference in calendar days between two YYYY-MM-DD strings
const getCalendarDaysDiff = (todayStr, pastStr) => {
  if (!todayStr || !pastStr) return null;
  const dToday = new Date(todayStr + 'T00:00:00Z');
  const dPast = new Date(pastStr + 'T00:00:00Z');
  return Math.round((dToday.getTime() - dPast.getTime()) / (1000 * 60 * 60 * 24));
};

// Record a completed wake-up challenge
const completeAlarm = async (req, res) => {
  try {
    const {
      alarm_id = null,
      alarm_time = '07:00 AM',
      alarm_label = 'Alarm',
      challenge_type = 'math',
      difficulty = 'Medium',
      time_taken_seconds = 30,
      accuracy_percent = 100,
      snooze_count = 0,
      status = 'Completed',
      client_date = null
    } = req.body;

    const userId = req.user.id;

    // Check previous completion date BEFORE recording this one (for daily streak calculation)
    const prevHistory = await get(
      `SELECT DATE(completed_at) as completed_date
       FROM alarm_history
       WHERE user_id = ?
       ORDER BY completed_at DESC
       LIMIT 1`,
      [userId]
    );

    const todayDate = client_date || new Date().toISOString().slice(0, 10);

    // Calculate XP
    let xpEarned = 40; // Base completion XP
    if (difficulty === 'Hard' || difficulty === 'Nightmare') {
      xpEarned += 15;
    }
    if (snooze_count === 0) {
      xpEarned += 15;
    }
    if (accuracy_percent === 100) {
      xpEarned += 10;
    }

    // Insert history record
    const historyRes = await run(
      `INSERT INTO alarm_history (
        user_id, alarm_id, alarm_time, alarm_label, challenge_type,
        difficulty, time_taken_seconds, accuracy_percent, snooze_count,
        status, xp_earned, completed_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, CURRENT_TIMESTAMP)`,
      [
        userId,
        alarm_id,
        alarm_time,
        alarm_label,
        challenge_type,
        difficulty,
        time_taken_seconds,
        accuracy_percent,
        snooze_count,
        status,
        xpEarned
      ]
    );

    // Fetch user to update streak and XP
    const user = await get('SELECT * FROM users WHERE id = ?', [userId]);

    let newStreak = 1;
    if (prevHistory && prevHistory.completed_date) {
      const daysDiff = getCalendarDaysDiff(todayDate, prevHistory.completed_date);
      if (daysDiff === 0) {
        // Multiple challenges completed on the same day:
        // Do NOT increment the day streak again today; maintain current active streak
        newStreak = Math.max(1, user.streak || 1);
      } else if (daysDiff === 1) {
        // Consecutive calendar day! Increment streak by 1
        newStreak = (user.streak || 0) + 1;
      } else {
        // Skipped 1 or more calendar days (daysDiff > 1):
        // Streak was broken; restart fresh 1-day streak today
        newStreak = 1;
      }
    } else {
      // First ever wake-up completion
      newStreak = 1;
    }

    const newBestStreak = Math.max(newStreak, user.best_streak || 0);
    const newXP = (user.xp || 0) + xpEarned;
    const newLevel = Math.floor(newXP / 100) + 1;

    await run(
      `UPDATE users
       SET streak = ?, best_streak = ?, xp = ?, level = ?, updated_at = CURRENT_TIMESTAMP
       WHERE id = ?`,
      [newStreak, newBestStreak, newXP, newLevel, userId]
    );

    // Check for badge unlocks
    const unlockedBadges = [];

    const tryAwardBadge = async (badgeKey, name, desc, icon) => {
      const existing = await get('SELECT id FROM user_badges WHERE user_id = ? AND badge_key = ?', [userId, badgeKey]);
      if (!existing) {
        await run(
          'INSERT INTO user_badges (user_id, badge_key, badge_name, description, icon) VALUES (?, ?, ?, ?, ?)',
          [userId, badgeKey, name, desc, icon]
        );
        unlockedBadges.push({ badge_key: badgeKey, badge_name: name, description: desc, icon });
      }
    };

    if (newStreak >= 3) {
      await tryAwardBadge('streak_3', 'Consistency Master', 'Maintained a 3-day wake-up streak', 'bolt');
    }
    if (newStreak >= 7) {
      await tryAwardBadge('streak_7', '7-Day Legend', 'Achieved an uninterrupted 7-day wake-up streak', 'crown');
    }
    if (snooze_count === 0) {
      await tryAwardBadge('no_snooze', 'Zero Snooze Hero', 'Woke up immediately on the first ring', 'shield');
    }
    if (time_taken_seconds <= 20) {
      await tryAwardBadge('speed_demon', 'Speed Demon', 'Solved wake-up challenge in under 20 seconds', 'speed');
    }
    if (difficulty === 'Nightmare') {
      await tryAwardBadge('nightmare_slayer', 'Nightmare Conqueror', 'Defeated a Nightmare-difficulty challenge', 'fire');
    }

    const updatedUser = await get('SELECT id, name, email, streak, best_streak, xp, level FROM users WHERE id = ?', [userId]);
    const historyItem = await get('SELECT * FROM alarm_history WHERE id = ?', [historyRes.lastID]);

    return res.status(201).json({
      success: true,
      message: 'Challenge completed successfully! Good morning!',
      history: historyItem,
      xp_earned: xpEarned,
      user: updatedUser,
      new_badges: unlockedBadges
    });
  } catch (error) {
    console.error('completeAlarm error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

// Get alarm history
const getHistory = async (req, res) => {
  try {
    const history = await all(
      'SELECT * FROM alarm_history WHERE user_id = ? ORDER BY completed_at DESC LIMIT 50',
      [req.user.id]
    );
    return res.json({ success: true, history });
  } catch (error) {
    console.error('getHistory error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

// Get stats dashboard data
const getStats = async (req, res) => {
  try {
    const userId = req.user.id;
    const user = await get('SELECT id, name, email, streak, best_streak, xp, level FROM users WHERE id = ?', [userId]);

    // Check if the current streak has expired due to missed days
    let currentStreak = user ? (user.streak || 0) : 0;
    if (currentStreak > 0) {
      const lastCompletion = await get(
        `SELECT DATE(completed_at) as completed_date
         FROM alarm_history
         WHERE user_id = ?
         ORDER BY completed_at DESC
         LIMIT 1`,
        [userId]
      );
      if (lastCompletion && lastCompletion.completed_date) {
        const todayDate = new Date().toISOString().slice(0, 10);
        const daysDiff = getCalendarDaysDiff(todayDate, lastCompletion.completed_date);
        if (daysDiff > 1) {
          // A full day was skipped; streak resets to 0
          currentStreak = 0;
          await run('UPDATE users SET streak = 0 WHERE id = ?', [userId]);
        }
      } else {
        currentStreak = 0;
        await run('UPDATE users SET streak = 0 WHERE id = ?', [userId]);
      }
    }

    // Aggregate metrics
    const totals = await get(
      `SELECT
        COUNT(*) as total_completed,
        AVG(accuracy_percent) as avg_accuracy,
        AVG(time_taken_seconds) as avg_time
       FROM alarm_history
       WHERE user_id = ?`,
      [userId]
    );

    const totalCompletions = totals && totals.total_completed ? totals.total_completed : 0;

    // Challenges solved breakdown
    const challengesBreakdown = await all(
      `SELECT challenge_type, COUNT(*) as count
       FROM alarm_history
       WHERE user_id = ?
       GROUP BY challenge_type`,
      [userId]
    );

    // Weekly activity (dynamically calculated for the user from alarm_history)
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const dayIndices = [1, 2, 3, 4, 5, 6, 0]; // Mon through Sun
    const todayIndex = new Date().getDay(); // 0 is Sun, 1 is Mon...

    const historyRows = await all(
      `SELECT DATE_FORMAT(completed_at, '%w') as day_of_week, COUNT(*) as count
       FROM alarm_history
       WHERE user_id = ? AND completed_at >= DATE_SUB(NOW(), INTERVAL 7 DAY)
       GROUP BY day_of_week`,
      [userId]
    );

    const countsByDay = {};
    for (const row of historyRows) {
      const d = parseInt(row.day_of_week, 10);
      countsByDay[d] = row.count;
    }

    const countsList = Object.values(countsByDay);
    const maxCount = countsList.length > 0 ? Math.max(...countsList) : 1;

    const weeklyActivity = dayIndices.map((dayIdx, i) => {
      const count = countsByDay[dayIdx] || 0;
      return {
        day: dayLabels[i],
        count,
        fraction: count > 0 ? (count / maxCount) : 0.08,
        isToday: dayIdx === todayIndex,
      };
    });

    const badges = await all(
      'SELECT * FROM user_badges WHERE user_id = ? ORDER BY unlocked_at DESC',
      [userId]
    );

    return res.json({
      success: true,
      stats: {
        current_streak: currentStreak,
        best_streak: user ? (user.best_streak || 0) : 0,
        alarms_completed: totalCompletions,
        challenges_solved: totalCompletions,
        accuracy_rate: totals && totals.avg_accuracy ? Math.round(totals.avg_accuracy) : 0,
        weekly_activity: weeklyActivity,
        xp: user ? (user.xp || 0) : 0,
        level: user ? (user.level || 1) : 1,
        challenges_breakdown: challengesBreakdown,
        badges: badges || []
      }
    });
  } catch (error) {
    console.error('getStats error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

// Get badges
const getBadges = async (req, res) => {
  try {
    const badges = await all(
      'SELECT * FROM user_badges WHERE user_id = ? ORDER BY unlocked_at DESC',
      [req.user.id]
    );
    return res.json({ success: true, badges });
  } catch (error) {
    console.error('getBadges error:', error);
    return res.status(500).json({ success: false, message: 'Internal server error' });
  }
};

module.exports = {
  completeAlarm,
  getHistory,
  getStats,
  getBadges
};
