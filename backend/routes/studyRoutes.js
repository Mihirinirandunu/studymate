// routes/studyRoutes.js
const express = require('express');
const router = express.Router();
const StudySession = require('../models/StudySession');

// Save study session
router.post('/save-session', async (req, res) => {
 try {
    console.log('📥 Received study session save request:');
    console.log('Body:', JSON.stringify(req.body, null, 2));

    const { userId, startTime, endTime, duration, sessionType, completedSessions, totalStudyTime } = req.body;

  // Validate required fields
    if (!userId || !startTime || !endTime || !duration) {
      console.log('❌ Missing required fields');
      return res.status(400).json({
        success: false,
        error: 'Missing required fields'
      });
    }

    const sessionDate = new Date(startTime);
    const dateStr = sessionDate.toISOString().split('T')[0];
    const weekNumber = getWeekNumber(sessionDate);
    const month = sessionDate.getMonth() + 1;
    const year = sessionDate.getFullYear();

    const session = new StudySession({
      userId,
      startTime: new Date(startTime),
      endTime: new Date(endTime),
      duration,
      sessionType: sessionType || 'work',
      completedSessions: completedSessions || 1,
      totalStudyTime: totalStudyTime || duration,
      date: dateStr,
      weekNumber,
      month,
      year
    });

    console.log('💾 Saving to database...');
    await session.save();
    console.log('✅ Study session saved with ID:', session._id);

    res.json({
      success: true,
      message: 'Study session saved successfully',
      sessionId: session._id
    });
  } catch (error) {
   console.log('❌ Error saving study session:', error);
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// Get user overview
router.get('/user-overview/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    
    const today = new Date();
    const todayStr = today.toISOString().split('T')[0];
    const weekNumber = getWeekNumber(today);
    const currentMonth = today.getMonth() + 1;
    const currentYear = today.getFullYear();

    // Today's stats
    const todaySessions = await StudySession.find({
      userId,
      date: todayStr,
      sessionType: 'work'
    });

    // This week's stats
    const weekSessions = await StudySession.find({
      userId,
      year: currentYear,
      weekNumber: weekNumber,
      sessionType: 'work'
    });

    // This month's stats
    const monthSessions = await StudySession.find({
      userId,
      year: currentYear,
      month: currentMonth,
      sessionType: 'work'
    });

    // All-time stats
    const allTimeSessions = await StudySession.find({
      userId,
      sessionType: 'work'
    });

    const overview = {
      today: {
        totalStudyTime: todaySessions.reduce((sum, s) => sum + s.duration, 0),
        sessionsCompleted: todaySessions.reduce((sum, s) => sum + s.completedSessions, 0)
      },
      week: {
        totalStudyTime: weekSessions.reduce((sum, s) => sum + s.duration, 0),
        sessionsCompleted: weekSessions.reduce((sum, s) => sum + s.completedSessions, 0)
      },
      month: {
        totalStudyTime: monthSessions.reduce((sum, s) => sum + s.duration, 0),
        sessionsCompleted: monthSessions.reduce((sum, s) => sum + s.completedSessions, 0)
      },
      allTime: {
        totalStudyTime: allTimeSessions.reduce((sum, s) => sum + s.duration, 0),
        sessionsCompleted: allTimeSessions.reduce((sum, s) => sum + s.completedSessions, 0),
        totalStudyDays: new Set(allTimeSessions.map(s => s.date)).size
      }
    };

    res.json({
      success: true,
      data: overview
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// Helper function to get week number
function getWeekNumber(date) {
  const firstDayOfYear = new Date(date.getFullYear(), 0, 1);
  const pastDaysOfYear = (date - firstDayOfYear) / 86400000;
  return Math.ceil((pastDaysOfYear + firstDayOfYear.getDay() + 1) / 7);
}

module.exports = router;