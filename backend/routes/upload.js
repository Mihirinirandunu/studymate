const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const auth = require('../authMiddleware');
const Resource = require('../models/Resource');
const router = express.Router();

// Configure multer for file storage
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    const uploadDir = 'uploads/';
    if (!fs.existsSync(uploadDir)) {
      fs.mkdirSync(uploadDir, { recursive: true });
    }
    cb(null, uploadDir);
  },
  filename: (req, file, cb) => {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    cb(null, file.fieldname + '-' + uniqueSuffix + path.extname(file.originalname));
  }
});


const upload = multer({
  storage: storage,
  limits: {
    fileSize: 50 * 1024 * 1024 // 50MB limit
  }
});

function getCorrectMimeType(file) {
  const ext = path.extname(file.originalname).toLowerCase();
  const mimeMap = {
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.png': 'image/png',
    '.gif': 'image/gif',
    '.pdf': 'application/pdf',
    '.doc': 'application/msword',
    '.docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    '.mp4': 'video/mp4',
    '.mp3': 'audio/mpeg',
    '.wav': 'audio/wav'
  };
  
  return mimeMap[ext] || file.mimetype;
}


// Upload file and create resource
router.post('/', auth, upload.single('file'), async (req, res) => {
  try {
    console.log('🔴 DEBUG: Upload request received');
    console.log('🔴 DEBUG: File details:', {
      originalname: req.file?.originalname,
      mimetype: req.file?.mimetype,
      size: req.file?.size,
      filename: req.file?.filename
    });
    console.log('🔴 DEBUG: Request body:', req.body);

    if (!req.file) {
      console.log('🔴 DEBUG: No file uploaded');
      return res.status(400).json({ message: 'No file uploaded' });
    }

    const resource = new Resource({
      name: req.body.name,
      type: req.body.type,
      subjectId: req.body.subjectId,
      fileName: req.file.originalname,
      fileSize: req.file.size,
      fileUrl: `/uploads/${req.file.filename}`,
      mimeType: req.file.mimetype,
      userId: req.user.id
    });

    const savedResource = await resource.save();
    console.log('🔴 DEBUG: Resource saved successfully:', savedResource._id);
    
    res.status(201).json(savedResource);
  } catch (error) {
    console.log('🔴 DEBUG: Upload processing error:', error);
    // Clean up uploaded file if error occurs
    if (req.file) {
      fs.unlinkSync(req.file.path);
    }
    res.status(400).json({ message: error.message });
  }
});

// Serve uploaded files
router.use('/uploads', express.static('uploads'));

module.exports = router;