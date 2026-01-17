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
    const plainResources = resources.map(resource => {
      const plainResource = resource.toObject();
      
      // Convert ObjectId to string
      if (plainResource._id) {
        plainResource._id = plainResource._id.toString();
      }
      if (plainResource.subjectId) {
        plainResource.subjectId = plainResource.subjectId.toString();
      }
      if (plainResource.userId) {
        plainResource.userId = plainResource.userId.toString();
      }
      
      return plainResource;
    });
    
    console.log('🔴 DEBUG: Converted resources to plain objects');
    res.json(plainResources); 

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
// Update a resource
router.put('/:id', auth, async (req, res) => {
  try {
    const resource = await Resource.findOne({
      _id: req.params.id,
      userId: req.user.id
    });
    
    if (!resource) {
      return res.status(404).json({ message: 'Resource not found' });
    }
    
    // Update resource fields
    Object.assign(resource, req.body);
    const updatedResource = await resource.save();
    
    res.json(updatedResource);
  } catch (error) {
    res.status(400).json({ message: error.message });
  }
});

// Delete a resource
router.delete('/:id', auth, async (req, res) => {
  try {
    const resource = await Resource.findOne({
      _id: req.params.id,
      userId: req.user.id
    });
    
    if (!resource) {
      return res.status(404).json({ message: 'Resource not found' });
    }
    
    await Resource.findByIdAndDelete(req.params.id);
    res.json({ message: 'Resource deleted successfully' });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
});

// Search resources
router.get('/subject/:subjectId/search', auth, async (req, res) => {
  try {
    const { q } = req.query;
    const resources = await Resource.find({
      subjectId: req.params.subjectId,
      userId: req.user.id,
      name: { $regex: q, $options: 'i' }
    }).sort({ createdAt: -1 });
    
    res.json(resources);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
});

module.exports = router;