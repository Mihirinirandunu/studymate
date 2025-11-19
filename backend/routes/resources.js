const express = require('express');
const router = express.Router();
const Resource = require('../models/Resource');
const auth = require('../authMiddleware');

// All routes now protected with auth middleware
router.get('/subject/:subjectId', auth, async (req, res) => {
  try {
    console.log('🔴 DEBUG: Fetching resources for subject:', req.params.subjectId);
    console.log('🔴 DEBUG: User ID:', req.user.id);
    
    const resources = await Resource.find({ 
      subjectId: req.params.subjectId,
      userId: req.user.id
    }).sort({ createdAt: -1 });
    
    console.log('🔴 DEBUG: Found resources:', resources.length);
    console.log('🔴 DEBUG: Resources:', resources);
    
    res.json(resources);
  } catch (error) {
    console.log('🔴 DEBUG: Error fetching resources:', error);
    res.status(500).json({ message: error.message });
  }
  
});

router.post('/', auth, async (req, res) => {
  try {
    const resource = new Resource({
      ...req.body,
      userId: req.user.id // Add user ID to resource
    });
    const savedResource = await resource.save();
    res.status(201).json(savedResource);
  } catch (error) {
    res.status(400).json({ message: error.message });
  }
});
module.exports = router;

// ... other routes with auth middleware