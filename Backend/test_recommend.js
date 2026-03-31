// Test script for /api/recommend endpoint
// Usage: node test_recommend.js

const fetch = require('node-fetch');

const API_URL = 'http://localhost:5000/api/recommend';
const AUTH_TOKEN = 'YOUR_JWT_TOKEN_HERE'; // Replace with a valid JWT for a test user

const payload = {
  skills: ['python', 'data analysis', 'machine learning'],
  interests: ['ai research', 'software engineering'],
  education: 'Masters in Computer Science',
  experience: '3 years',
  // preferences: ['remote', 'startup'] // Optional, not in ML schema
};

async function testRecommend() {
  try {
    const res = await fetch(API_URL, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${AUTH_TOKEN}`
      },
      body: JSON.stringify(payload)
    });
    const data = await res.json();
    console.log('Status:', res.status);
    console.log('Response:', JSON.stringify(data, null, 2));
  } catch (err) {
    console.error('Error:', err);
  }
}

testRecommend();
