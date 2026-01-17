const express = require('express');
const router = express.Router();
const { GoogleGenerativeAI } = require('@google/generative-ai');

// Load Gemini API key
const GEMINI_API_KEY = process.env.GEMINI_API_KEY;

if (!GEMINI_API_KEY) {
  console.error('❌ GEMINI_API_KEY not found in .env');
}
const modelName = process.env.GEMINI_MODEL || 'gemini-3-flash-preview';
// Initialize Gemini
const genAI = new GoogleGenerativeAI(GEMINI_API_KEY);
const model = genAI.getGenerativeModel({ 
  model: modelName,
  // This ensures the AI always returns JSON for your subtasks
  generationConfig: { responseMimeType: "application/json" }
});
function parseQuizFromText(text) {
  const questions = [];
  const lines = text.split('\n');
  let currentQuestion = null;
  
  for (const line of lines) {
    const trimmedLine = line.trim();
    
    if (trimmedLine.match(/^\d+\./)) {
      // New question
      if (currentQuestion) questions.push(currentQuestion);
      currentQuestion = {
        question: trimmedLine.replace(/^\d+\.\s*/, ''),
        options: [],
        correctAnswer: '',
        explanation: '',
        type: 'multiple-choice'
      };
    } else if (trimmedLine.match(/^[a-d]\)/i) && currentQuestion) {
      // Option
      currentQuestion.options.push(trimmedLine);
      if (trimmedLine.toLowerCase().includes('[correct]')) {
        currentQuestion.correctAnswer = trimmedLine.replace(/\[correct\]/gi, '').trim();
      }
    } else if (trimmedLine.toLowerCase().startsWith('answer:') && currentQuestion) {
      currentQuestion.correctAnswer = trimmedLine.replace(/^answer:\s*/i, '');
    } else if (trimmedLine.toLowerCase().startsWith('explanation:') && currentQuestion) {
      currentQuestion.explanation = trimmedLine.replace(/^explanation:\s*/i, '');
    }
  }
  
  if (currentQuestion) questions.push(currentQuestion);
  return questions;
}


// Validate request body
const validateAIRequest = (req, res, next) => {
  const { mainTask, priority, startDate, endDate } = req.body;

  if (!mainTask || !priority || !startDate || !endDate) {
    return res.status(400).json({
      success: false,
      error: 'Missing required fields: mainTask, priority, startDate, endDate',
    });
  }

  next();
};

// Generate subtasks
router.post('/generate-subtasks', validateAIRequest, async (req, res) => {
  try {
    const { mainTask, priority, startDate, endDate } = req.body;

    const prompt = `
Break down the following task into 3–6 subtasks.

Main Task: ${mainTask}
Priority: ${priority}
Timeline: ${startDate} to ${endDate}

Rules:
- specific and actionable subtasks
- Logical order
- Return ONLY valid JSON
- No explanations
- Do NOT include markdown code blocks (like \`\`\`json).
- Do NOT include any introductory text.

Format:
[
  {
    "name": "Subtask name",
    "description": "Short description",
    "estimated_hours": 2,
    "priority": "High"
  }
]
`;

    const result = await model.generateContent(prompt);
    const text = result.response.text();

    // Extract JSON safely
    const jsonStart = text.indexOf('[');
    const jsonEnd = text.lastIndexOf(']') + 1;

    if (jsonStart === -1 || jsonEnd === -1) {
      throw new Error('Invalid AI response format');
    }

    const subtasks = JSON.parse(text.substring(jsonStart, jsonEnd));

    res.json({
      success: true,
      subtasks,
      message: `Generated ${subtasks.length} subtasks successfully`,
    });

  } catch (error) {
    console.error('🔥 Gemini Error:', error.message);

    res.status(500).json({
      success: false,
      error: 'Failed to generate subtasks using AI',
      details: error.message,
    });
  }
});

// Test endpoint
router.get('/test', async (req, res) => {
  try {
    const result = await model.generateContent('Say: Gemini API working');
    res.json({
      success: true,
      message: result.response.text(),
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message,
    });
  }
});
// New AI endpoints
router.post('/summarize-resource', async (req, res) => {
  try {
    const { resourceId, resourceName, resourceType, summaryLength, additionalContext } = req.body;
    
    // Validate required fields
    if (!resourceId || !resourceName || !resourceType) {
      return res.status(400).json({
        success: false,
        error: 'Missing required fields: resourceId, resourceName, resourceType',
      });
    }
    
    // Build prompt for summarization
    const prompt = `
Summarize the following ${resourceType} resource titled "${resourceName}":
${additionalContext ? `Context: ${additionalContext}` : ''}

Please provide a ${summaryLength || 'medium'} summary that includes:
1. Main topics and concepts
2. Key takeaways
3. Important details to remember
4. Potential applications or examples

Format the summary in clear, organized paragraphs.
`;
    
    const result = await model.generateContent(prompt);
    const summary = result.response.text();
    
    res.json({
      success: true,
      summary: summary,
      resourceId: resourceId,
      resourceName: resourceName
    });
  } catch (error) {
    console.error('Summarization error:', error);
    res.status(500).json({ 
      success: false, 
      error: 'Failed to generate summary',
      details: error.message 
    });
  }
});

router.post('/generate-quiz', async (req, res) => {
  try {
    const { 
      resourceId, 
      resourceName, 
      resourceType, 
      numberOfQuestions = 5, 
      difficulty = 'medium', 
      questionTypes = ['multiple-choice', 'true-false'] 
    } = req.body;
    
    // Validate required fields
    if (!resourceId || !resourceName || !resourceType) {
      return res.status(400).json({
        success: false,
        error: 'Missing required fields: resourceId, resourceName, resourceType',
      });
    }
    
    const prompt = `
Create a quiz based on the ${resourceType} resource titled "${resourceName}".

Requirements:
- Number of questions: ${numberOfQuestions}
- Difficulty level: ${difficulty}
- Question types: ${questionTypes.join(', ')}

For each question, provide in JSON format:
1. question: The question text
2. options: Array of options (if multiple-choice)
3. correctAnswer: The correct answer
4. explanation: Brief explanation of why this is correct
5. type: Question type (multiple-choice, true-false, short-answer)

Return ONLY a valid JSON array. No markdown, no extra text.

Example format:
[
  {
    "question": "What is the capital of France?",
    "options": ["London", "Berlin", "Paris", "Madrid"],
    "correctAnswer": "Paris",
    "explanation": "Paris is the capital and most populous city of France.",
    "type": "multiple-choice"
  }
]
`;
    
    const result = await model.generateContent(prompt);
    const responseText = result.response.text();
    
    // Clean the response text
    let cleanedText = responseText;
    
    // Remove markdown code blocks
    if (cleanedText.includes('```json')) {
      cleanedText = cleanedText.replace(/```json\s*/g, '').replace(/```/g, '');
    } else if (cleanedText.includes('```')) {
      cleanedText = cleanedText.replace(/```\s*/g, '').replace(/```/g, '');
    }
    
    // Try to parse as JSON
    let quizQuestions;
    try {
      quizQuestions = JSON.parse(cleanedText);
    } catch (parseError) {
      console.log('Failed to parse as JSON, trying text parsing:', parseError.message);
      quizQuestions = parseQuizFromText(responseText);
    }
    
    // Ensure quizQuestions is an array
    if (!Array.isArray(quizQuestions)) {
      quizQuestions = [quizQuestions];
    }
    
    res.json({
      success: true,
      quizQuestions: quizQuestions,
      resourceId: resourceId,
      totalQuestions: quizQuestions.length,
      message: `Generated ${quizQuestions.length} quiz questions`
    });
  } catch (error) {
    console.error('Quiz generation error:', error);
    res.status(500).json({ 
      success: false, 
      error: 'Failed to generate quiz',
      details: error.message 
    });
  }
});

router.post('/extract-concepts', async (req, res) => {
  try {
    const { resourceId, resourceName, maxConcepts = 8 } = req.body;
    
    // Validate required fields
    if (!resourceId || !resourceName) {
      return res.status(400).json({
        success: false,
        error: 'Missing required fields: resourceId, resourceName',
      });
    }
    
    const prompt = `
Extract the ${maxConcepts} most important key concepts from the resource titled "${resourceName}".

For each concept, provide:
1. The concept name
2. Brief description (1-2 sentences)

Return the concepts as a JSON array of strings (just the concept names).
Format: ["Concept 1", "Concept 2", "Concept 3"]

Do not include numbers or descriptions in the response, just the array.
`;
    
    const result = await model.generateContent(prompt);
    const responseText = result.response.text();
    
    let concepts;
    try {
      // Try to parse as JSON array
      concepts = JSON.parse(responseText);
      
      // Ensure it's an array
      if (!Array.isArray(concepts)) {
        throw new Error('Response is not an array');
      }
      
      // Clean each concept
      concepts = concepts.map(concept => {
        if (typeof concept === 'string') {
          // Remove numbering like "1. " or "1) "
          return concept.replace(/^\d+[\.\)]\s*/, '').trim();
        }
        return String(concept).trim();
      });
      
      // Limit to maxConcepts
      concepts = concepts.slice(0, maxConcepts);
      
    } catch (parseError) {
      console.log('Failed to parse JSON, extracting from text:', parseError.message);
      
      // Fallback: parse from text
      concepts = responseText.split('\n')
        .filter(line => line.trim().length > 0)
        .map(line => {
          // Remove numbering and descriptions
          return line.replace(/^\d+[\.\)]\s*/, '')
                    .split(':')[0] // Take only part before colon if exists
                    .split('-')[0] // Take only part before dash if exists
                    .trim();
        })
        .filter(concept => concept.length > 0)
        .slice(0, maxConcepts);
    }
    
    res.json({
      success: true,
      keyConcepts: concepts,
      resourceId: resourceId,
      totalConcepts: concepts.length
    });
  } catch (error) {
    console.error('Concept extraction error:', error);
    res.status(500).json({ 
      success: false, 
      error: 'Failed to extract concepts',
      details: error.message 
    });
  }
});

module.exports = router;
