const express = require('express');
const router = express.Router();
const db = require('../db'); 
const { nanoid } = require('nanoid'); 

// POST /api/users/onboard
router.post('/onboard', async (req, res) => {
  const { keycloak_id, email, dob, phone_number, referred_by_code } = req.body;

  if (!keycloak_id || !email || !dob) {
    return res.status(400).json({ error: "Missing required fields: keycloak_id, email, and dob." });
  }

  try {
    // 1. Check existence using your 'keycloak_id' column
    const existingUser = await db.query("SELECT * FROM users WHERE keycloak_id = $1", [keycloak_id]);
    
    if (existingUser.rows.length > 0) {
      return res.status(200).json({ message: "Existing user found", user: existingUser.rows[0] });
    }

    // 2. Generate referral code
    let referral_code = nanoid(8).toUpperCase(); 

    // 3. Resolve "Referred By" logic (Matches your UUID foreign key)
    let referred_by_id = null;
    if (referred_by_code) {
      const referrer = await db.query("SELECT id FROM users WHERE referral_code = $1", [referred_by_code]);
      if (referrer.rows.length > 0) {
        referred_by_id = referrer.rows[0].id;
      }
    }

    // 4. Insert into 'users' matching your schema exactly
    const insertQuery = `
      INSERT INTO users (keycloak_id, email, dob, phone_number, referral_code, referred_by_id)
      VALUES ($1, $2, $3, $4, $5, $6)
      RETURNING *;
    `;
    
    const newUser = await db.query(insertQuery, [
      keycloak_id, 
      email, 
      dob, 
      phone_number,
      referral_code, 
      referred_by_id
    ]);

    res.status(201).json({ message: "User onboarded successfully", user: newUser.rows[0] });

  } catch (err) {
    console.error("❌ Onboarding Error:", err.message);
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;