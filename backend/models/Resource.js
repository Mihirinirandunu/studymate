const mongoose = require('mongoose');

const resourceSchema = new mongoose.Schema({
  name: {
    type: String,
    required: true,
    trim: true
  },
  type: {
    type: String,
    enum: ['doc', 'video', 'audio', 'photo'],
    required: true
  },
  subjectId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Subject',
    required: true
  },
   userId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true
  },
  fileName: {
    type: String,
    required: true
  },
  fileSize: {
    type: Number,
    required: true
  },
  fileUrl: {
    type: String,
    required: false // Optional for now
  },
   mimeType: {
    type: String,
    required: true
  },
  createdAt: {
    type: Date,
    default: Date.now
  }
});
resourceSchema.index({ subjectId: 1, createdAt: -1 });
resourceSchema.index({ userId: 1 });
resourceSchema.index({ name: 'text' });

module.exports = mongoose.model('Resource', resourceSchema);

// Index for better search performance
resourceSchema.index({ name: 'text' });

module.exports = mongoose.model('Resource', resourceSchema);
