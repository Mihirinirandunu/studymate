const jwt = require('jsonwebtoken');
const JWT_SECRET = 'seebWABdCdgGcmqy'; 

const authMiddleware = (req, res, next) => {
  // Get token from the 'Authorization' header
  const authHeader = req.headers.authorization;

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ message: 'No token provided, authorization denied' });
  }

  try {
    // Extract token (e.g., "Bearer <token>")
    const token = authHeader.split(' ')[1];
    
    // Verify token
    const decoded = jwt.verify(token, JWT_SECRET);
    
    // Add user from payload to the request object
    req.user = decoded; // This will add { id: '...', name: '...' } to req
    next(); // Move to the next function (the route handler)
  } catch (err) {
    res.status(401).json({ message: 'Token is not valid' });
  }
};

module.exports = authMiddleware;
