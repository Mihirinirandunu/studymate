// models/StudyGroup.js
const mongoose = require('mongoose');

const studyGroupSchema = new mongoose.Schema({
  name: { type: String, required: true },
  subject: { type: String, required: true },
  description: { type: String },
  code: { type: String, unique: true }, // For joining
  adminId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  members: [{
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
    joinedAt: { type: Date, default: Date.now },
    role: { type: String, enum: ['admin', 'member'], default: 'member' }
  }],
  createdAt: { type: Date, default: Date.now }
});

// models/GroupStudySession.js
const groupStudySessionSchema = new mongoose.Schema({
  groupId: { type: mongoose.Schema.Types.ObjectId, ref: 'StudyGroup', required: true },
  participants: [{
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
    duration: { type: Number, default: 0 }, // in minutes
    joinedAt: { type: Date, default: Date.now },
    leftAt: { type: Date }
  }],
  startedAt: { type: Date, default: Date.now },
  endedAt: { type: Date },
  totalDuration: { type: Number, default: 0 }
});

// models/GroupActivity.js
const groupActivitySchema = new mongoose.Schema({
  groupId: { type: mongoose.Schema.Types.ObjectId, ref: 'StudyGroup' },
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
  type: { type: String, enum: ['study', 'task', 'resource'] },
  duration: { type: Number }, // for study sessions
  taskId: { type: mongoose.Schema.Types.ObjectId, ref: 'Task' },
  resourceId: { type: mongoose.Schema.Types.ObjectId, ref: 'Resource' },
  timestamp: { type: Date, default: Date.now }
});