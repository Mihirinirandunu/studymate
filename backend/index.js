import dotenv from 'dotenv';
dotenv.config();
import path from 'path';


const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
const bcrypt = require('bcryptjs'); // For hashing passwords
const jwt = require('jsonwebtoken'); // For auth tokens
const aiRoutes = require('./routes/ai.routes');

// Import the Note model
const authMiddleware = require('./authMiddleware');
const Note = require('./models/Resource'); 
const User = require('./User');
const Subject = require('./subjectModel')
const studyRoutes = require('./routes/studyRoutes');
const JWT_SECRET = 'seebWABdCdgGcmqy'; 

const app = express();
app.use(cors());
app.use(express.json());

// Load environment variables
const PORT = process.env.PORT || 3002;
const MONGODB_URI = process.env.MONGODB_URI || 'mongodb+srv://mihirinirandunu_db_user:seebWABdCdgGcmqy@cluster0.jtukqq8.mongodb.net/';
const FRONTEND_URL = process.env.FRONTEND_URL || 'http://localhost:3002';

app.use(cors({
  origin: ['http://localhost:8080', 'http://10.0.2.2:3002', 'http://localhost:3002', 'http://192.168.1.21:3002'],
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'Accept']
})); 
app.use(express.json()); 

app.use((err, req, res, next) => {
  console.log(`${new Date().toISOString()} - ${req.method} ${req.url}`);
  next();
  });

// 4. Connect to MongoDB
const mongoURI = 'mongodb+srv://mihirinirandunu_db_user:seebWABdCdgGcmqy@cluster0.jtukqq8.mongodb.net/';

mongoose.connect(mongoURI, {
  useNewUrlParser: true,
  useUnifiedTopology: true,
})
.then(() => {
  console.log('Successfully connected to MongoDB!');
})
.catch((err) => {
  console.error('Error connecting to MongoDB:', err);
});
app.get('/api', (req, res) => {
  res.json({ message: 'StudyApp API is working!' });
});

app.get('/health', (req, res) => {
  res.json({ 
    status: 'OK', 
    timestamp: new Date().toISOString(),
    database: mongoose.connection.readyState === 1 ? 'connected' : 'disconnected',
    uptime: process.uptime()
  });
});

app.get('/api/ai/test', (req, res) => {
  res.json({ 
    success: true, 
    message: 'AI endpoint is working',
    note: 'Make sure OPENAI_API_KEY is set in .env file'
  });
});

app.use('/api/resources', require('./routes/resources'));
app.use('/api/upload', require('./routes/upload'));
app.use('/api/study', require('./routes/studyRoutes'))
app.use('/api/ai', aiRoutes);
app.use('/uploads', express.static(path.join(process.cwd(), 'uploads')));

app.use((err, req, res, next) => {
  console.error('🔥 Server Error:', {
    message: err.message,
    stack: err.stack,
    url: req.url,
    method: req.method,
    body: req.body
  });
  
  res.status(err.status || 500).json({
    success: false,
    error: process.env.NODE_ENV === 'production' 
      ? 'Internal server error' 
      : err.message,
    ...(process.env.NODE_ENV === 'development' && { stack: err.stack })
  });
});
if (require.main === module) {
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`
🚀 StudyApp Backend Server Started!
📡 Port: ${PORT}
🌍 URL: http://localhost:${PORT}
🔗 Frontend: ${FRONTEND_URL}
🗄️  Database: ${mongoose.connection.readyState === 1 ? 'Connected ✅' : 'Disconnected ❌'}
🤖 AI Endpoint: http://localhost:${PORT}/api/ai/generate-subtasks
🏥 Health Check: http://localhost:${PORT}/health
📊 API Info: http://localhost:${PORT}/api
    `);
  });
}
module.exports = app;
// --- REGISTER a new user ---
app.post('/api/register', async (req, res) => {
  try {
    const { name, email, password } = req.body;

    // Check if user already exists
    const existingUser = await User.findOne({ email });
    if (existingUser) {
      return res.status(400).json({ message: 'User with this email already exists' });
    }

    // Hash the password
    const salt = await bcrypt.genSalt(10);
    const hashedPassword = await bcrypt.hash(password, salt);

    // Create and save the new user
    const newUser = new User({
      name,
      email,
      password: hashedPassword,
    });
    await newUser.save();

    res.status(201).json({ message: 'User registered successfully' });

  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// --- LOGIN a user ---
app.post('/api/login', async (req, res) => {
  try {
    const { email, password } = req.body;

    // Check if user exists
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(400).json({ message: 'Invalid email or password' });
    }

    // Check if password is correct
    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      return res.status(400).json({ message: 'Invalid email or password' });
    }

    // Create a JWT token
    const token = jwt.sign(
      { id: user._id, name: user.name }, // This data is stored in the token
      JWT_SECRET,
      { expiresIn: '30d' } // Token lasts for 30 days
    );

    res.status(200).json({ token, message: 'Login successful' });

  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});


// 5. Define your API Routes (CRUD Operations)

// CREATE a new subject (Protected by authMiddleware)

app.post('/api/subjects', authMiddleware, async (req, res) => {
  try {
    const { name } = req.body;
    if (!name) {
      return res.status(400).json({ message: 'Subject name is required' });
    }
    
    const newSubject = new Subject({
      name,
      user: req.user.id, // Get user ID from the auth token
    });
    
    const savedSubject = await newSubject.save();
    res.status(201).json(savedSubject);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET all subjects for the logged-in user (Protected)
// This is the GET route that runs when the screen loads
app.get('/api/subjects', authMiddleware, async (req, res) => {
  try {
    // Find all subjects where the 'user' field matches the logged-in user's ID
    const subjects = await Subject.find({ user: req.user.id }).sort({ createdAt: -1 });
    res.status(200).json(subjects);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// --- DELETE a subject by ID (Protected) ---
app.delete('/api/subjects/:id', authMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    
    // Find the subject and check if it belongs to the logged-in user
    const subject = await Subject.findOne({ _id: id, user: req.user.id });
    
    if (!subject) {
      return res.status(404).json({ message: 'Subject not found' });
    }

    // Delete the subject
    await Subject.findByIdAndDelete(id);
    
    res.status(200).json({ message: 'Subject deleted successfully' });
  } catch (err) {
    console.error('Error deleting subject:', err);
    res.status(500).json({ error: err.message });
  }
});


