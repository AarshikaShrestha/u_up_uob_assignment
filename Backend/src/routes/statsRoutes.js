const express = require('express');
const router = express.Router();
const {
  completeAlarm,
  getHistory,
  getStats,
  getBadges
} = require('../controllers/statsController');
const { authenticateToken } = require('../middleware/auth');

router.use(authenticateToken);

router.post('/complete', completeAlarm);
router.get('/history', getHistory);
router.get('/stats', getStats);
router.get('/badges', getBadges);

module.exports = router;
