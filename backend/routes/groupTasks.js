// routes/groupTasks.js
const express = require('express');
const router = express.Router();
const GroupTask = require('../models/GroupTask');

// Get all tasks for a group
router.get('/:groupId/tasks', async (req, res) => {
  try {
    const { groupId } = req.params;
    const tasks = await GroupTask.find({ groupId })
      .populate('createdBy', 'name email')
      .populate('assignedTo.userId', 'name email')
      .sort({ dueDate: 1, priority: -1 });
    
    res.json(tasks);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Create group task
router.post('/tasks/create', async (req, res) => {
  try {
    const { groupId, title, description, dueDate, priority, assignedTo } = req.body;
    
    const task = new GroupTask({
      groupId,
      title,
      description,
      dueDate,
      priority,
      createdBy: req.userId,
      assignedTo: assignedTo.map(userId => ({
        userId,
        status: 'pending'
      })),
      isGroupTask: true
    });
    
    await task.save();
    
    // Populate for response
    await task.populate('createdBy', 'name');
    await task.populate('assignedTo.userId', 'name');
    
    res.json({ success: true, task });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Update task status (for assigned members)
router.put('/tasks/:taskId/status', async (req, res) => {
  try {
    const { taskId } = req.params;
    const { status } = req.body;
    
    const task = await GroupTask.findById(taskId);
    
    if (!task) {
      return res.status(404).json({ error: 'Task not found' });
    }
    
    // Update the status for the current user
    const assignment = task.assignedTo.find(
      a => a.userId.toString() === req.userId.toString()
    );
    
    if (assignment) {
      assignment.status = status;
      
      // Check if all assignments are completed
      const allCompleted = task.assignedTo.every(a => a.status === 'completed');
      task.completed = allCompleted;
      
      await task.save();
    }
    
    res.json({ success: true, task });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// routes/groupResources.js
const GroupResource = require('../models/GroupResource');

// Get all resources for a group
router.get('/:groupId/resources', async (req, res) => {
  try {
    const { groupId } = req.params;
    const { type } = req.query;
    
    const filter = { groupId };
    if (type) filter.type = type;
    
    const resources = await GroupResource.find(filter)
      .populate('uploadedBy', 'name')
      .sort({ createdAt: -1 });
    
    res.json(resources);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Upload resource
router.post('/resources/upload', async (req, res) => {
  try {
    const { groupId, title, description, type, url, content, tags } = req.body;
    
    const resource = new GroupResource({
      groupId,
      title,
      description,
      type,
      url,
      content,
      uploadedBy: req.userId,
      tags: tags || []
    });
    
    await resource.save();
    await resource.populate('uploadedBy', 'name');
    
    res.json({ success: true, resource });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});