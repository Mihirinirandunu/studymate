// routes/studyGroup.js
const express = require('express');
const router = express.Router();
const StudyGroup = require('../models/StudyGroup');
const GroupStudySession = require('../models/GroupStudySession');

// Create study group
router.post('/create', async (req, res) => {
  try {
    const { name, subject, description } = req.body;
    const adminId = req.userId;
    
    const group = new StudyGroup({
      name,
      subject,
      description,
      adminId,
      code: Math.random().toString(36).substr(2, 8).toUpperCase(),
      members: [{ userId: adminId, role: 'admin' }]
    });
    
    await group.save();
    res.json({ success: true, group });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Join group by code
router.post('/join', async (req, res) => {
  try {
    const { code } = req.body;
    const group = await StudyGroup.findOne({ code });
    
    if (!group) {
      return res.status(404).json({ error: 'Group not found' });
    }
    
    // Check if already a member
    const isMember = group.members.some(m => 
      m.userId.toString() === req.userId.toString()
    );
    
    if (!isMember) {
      group.members.push({
        userId: req.userId,
        role: 'member'
      });
      await group.save();
    }
    
    res.json({ success: true, group });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Start group study session
router.post('/session/start', async (req, res) => {
  try {
    const { groupId } = req.body;
    
    const session = new GroupStudySession({
      groupId,
      participants: [{
        userId: req.userId,
        joinedAt: new Date()
      }]
    });
    
    await session.save();
    res.json({ success: true, session });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Update session (when user ends study)
router.post('/session/update', async (req, res) => {
  try {
    const { sessionId, duration } = req.body;
    
    const session = await GroupStudySession.findById(sessionId);
    if (!session) {
      return res.status(404).json({ error: 'Session not found' });
    }
    
    // Update participant's duration
    const participant = session.participants.find(p => 
      p.userId.toString() === req.userId.toString()
    );
    
    if (participant) {
      participant.duration = duration;
      participant.leftAt = new Date();
    }
    
    // Recalculate total duration
    session.totalDuration = session.participants.reduce(
      (sum, p) => sum + (p.duration || 0), 0
    );
    
    await session.save();
    res.json({ success: true, session });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get group activity stats
router.get('/:groupId/activity', async (req, res) => {
  try {
    const { groupId } = req.params;
    const { period } = req.query; // daily, weekly, monthly
    
    const sessions = await GroupStudySession.find({ groupId })
      .populate('participants.userId', 'name email')
      .sort({ startedAt: -1 });
    
    // Calculate stats
    const totalStudyTime = sessions.reduce((sum, s) => sum + s.totalDuration, 0);
    
    // Individual contributions
    const memberContributions = {};
    sessions.forEach(session => {
      session.participants.forEach(p => {
        const userId = p.userId._id.toString();
        if (!memberContributions[userId]) {
          memberContributions[userId] = {
            user: p.userId,
            totalDuration: 0,
            sessions: 0
          };
        }
        memberContributions[userId].totalDuration += p.duration || 0;
        memberContributions[userId].sessions += 1;
      });
    });
    
    res.json({
      totalStudyTime,
      totalSessions: sessions.length,
      memberContributions: Object.values(memberContributions),
      recentSessions: sessions.slice(0, 10)
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});