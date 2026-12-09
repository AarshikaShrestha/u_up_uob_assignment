const express = require('express');
const router = express.Router();
const {
  getAlarms,
  createAlarm,
  updateAlarm,
  toggleAlarm,
  deleteAlarm
} = require('../controllers/alarmController');
const { authenticateToken } = require('../middleware/auth');

router.use(authenticateToken);

router.get('/', getAlarms);
router.post('/', createAlarm);
router.put('/:id', updateAlarm);
router.patch('/:id/toggle', toggleAlarm);
router.delete('/:id', deleteAlarm);

module.exports = router;
