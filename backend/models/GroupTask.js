// models/GroupTask.js (extend your existing Task model)
const groupTaskSchema = new mongoose.Schema({
  // Your existing task fields
  title: { type: String, required: true },
  description: { type: String },
  dueDate: { type: Date },
  priority: { type: String, enum: ['low', 'medium', 'high'], default: 'medium' },
  completed: { type: Boolean, default: false },
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
  
  // Group-specific fields
  groupId: { type: mongoose.Schema.Types.ObjectId, ref: 'StudyGroup', required: true },
  assignedTo: [{ 
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
    status: { type: String, enum: ['pending', 'in-progress', 'completed'], default: 'pending' }
  }],
  createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  isGroupTask: { type: Boolean, default: true }
});

// models/GroupResource.js
const groupResourceSchema = new mongoose.Schema({
  title: { type: String, required: true },
  description: { type: String },
  type: { type: String, enum: ['document', 'link', 'note', 'file'], required: true },
  url: { type: String }, // For links or file URLs
  content: { type: String }, // For notes
  uploadedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  groupId: { type: mongoose.Schema.Types.ObjectId, ref: 'StudyGroup', required: true },
  tags: [{ type: String }],
  createdAt: { type: Date, default: Date.now }
});