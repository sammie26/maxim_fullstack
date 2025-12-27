require("dotenv").config();
const express = require("express");
const cors = require("cors");
const db = require("./db");
const userRoutes = require("./routes/userRoutes");

const app = express();

app.use(cors());
app.use(express.json());

// --- 🕵️ DEBUGGER ---
app.use((req, res, next) => {
  console.log(`\n--- 🕵️ Incoming: ${req.method} ${req.url} ---`);
  next();
});

// --- 🚀 LIVE ROUTES ---

/**
 * 1. GET TRANSACTIONS
 * Fetches transaction history and calculates balance for a specific Keycloak ID.
 */
app.get("/api/transactions/:keycloakId", async (req, res) => {
  const { keycloakId } = req.params;
  console.log(
    `✅ MATCHED: GET /api/transactions for Keycloak ID: ${keycloakId}`
  );

  try {
    const userLookup = await db.query(
      "SELECT id FROM users WHERE keycloak_id = $1",
      [keycloakId]
    );

    if (userLookup.rows.length === 0) {
      console.log("❌ User not found in database.");
      return res.status(404).json({ error: "User not found" });
    }

    const internalUuid = userLookup.rows[0].id;

    const query =
      "SELECT * FROM transactions WHERE user_id = $1 ORDER BY created_at DESC";
    const result = await db.query(query, [internalUuid]);

    const balance = result.rows.reduce((acc, t) => {
      const amt = parseFloat(t.amount) || 0;
      return t.type === "p2p_received" || t.type === "cashback"
        ? acc + amt
        : acc - amt;
    }, 0);

    console.log(
      `💰 Calculated Balance for ${keycloakId}: ${balance.toFixed(2)}`
    );
    res.json({ balance: balance.toFixed(2), transactions: result.rows });
  } catch (err) {
    console.error("❌ DB ERROR:", err.message);
    res.status(500).json({ error: err.message });
  }
});

/**
 * 2. GET USER CARDS
 * Fetches all cards except terminated ones for a specific Keycloak ID.
 */
app.get("/api/cards/:keycloakId", async (req, res) => {
  const { keycloakId } = req.params;
  console.log(`✅ MATCHED: GET /api/cards for Keycloak ID: ${keycloakId}`);

  try {
    const userLookup = await db.query(
      "SELECT id FROM users WHERE keycloak_id = $1",
      [keycloakId]
    );

    if (userLookup.rows.length === 0) {
      console.log("❌ User not found in database.");
      return res.status(404).json({ error: "User not found" });
    }

    // ✅ FIX: Removed 'ORDER BY created_at DESC' because the column doesn't exist in your cards table
    const cards = await db.query(
      "SELECT * FROM cards WHERE user_id = $1 AND status != 'terminated'",
      [userLookup.rows[0].id]
    );
    res.json(cards.rows);
  } catch (err) {
    console.error("❌ DB ERROR:", err.message);
    res.status(500).json({ error: err.message });
  }
});

/**
 * 3. POST ADD CARD
 */
app.post("/api/cards/", async (req, res) => {
  const {
    keycloakId,
    card_name,
    card_number,
    cvv,
    expiry_date,
    pin_hash,
    color,
  } = req.body;

  if (!keycloakId || !card_number || !cvv || !expiry_date || !pin_hash) {
    return res.status(400).json({ error: "Missing required card details." });
  }

  try {
    const userLookup = await db.query(
      "SELECT id FROM users WHERE keycloak_id = $1",
      [keycloakId]
    );

    if (userLookup.rows.length === 0) {
      return res.status(404).json({ error: "User not found." });
    }

    const internalUserId = userLookup.rows[0].id;
    const lastFour = card_number.slice(-4);

    const insertQuery = `
            INSERT INTO cards (
                user_id, card_name, card_number, cvv, expiry_date, 
                pin_hash, color, last_four, balance, status
            ) 
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10) 
            RETURNING *;
        `;

    const result = await db.query(insertQuery, [
      internalUserId,
      card_name || "My Card",
      card_number,
      cvv,
      expiry_date,
      pin_hash,
      color || "orange",
      lastFour,
      0.0,
      "active",
    ]);

    res
      .status(201)
      .json({ message: "Card linked successfully", card: result.rows[0] });
  } catch (err) {
    if (err.code === "23505") {
      return res
        .status(409)
        .json({ error: "This card number is already registered." });
    }
    res.status(500).json({ error: err.message });
  }
});

/**
 * 4. UPDATE CARD (PATCH)
 */
app.patch("/api/cards/:cardId", async (req, res) => {
  const { cardId } = req.params;
  const { status, pin_hash } = req.body;

  try {
    let result;
    if (status) {
      result = await db.query(
        "UPDATE cards SET status = $1 WHERE id = $2 RETURNING *",
        [status, cardId]
      );
    } else if (pin_hash) {
      result = await db.query(
        "UPDATE cards SET pin_hash = $1 WHERE id = $2 RETURNING *",
        [pin_hash, cardId]
      );
    } else {
      return res.status(400).json({ error: "Nothing to update." });
    }

    if (result.rows.length === 0)
      return res.status(404).json({ error: "Card not found." });
    res.json({ success: true, card: result.rows[0] });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

/**
 * 5. TERMINATE CARD (DELETE)
 */
app.delete("/api/cards/:cardId", async (req, res) => {
  const { cardId } = req.params;
  try {
    const result = await db.query(
      "UPDATE cards SET status = 'terminated' WHERE id = $1 RETURNING *",
      [cardId]
    );
    if (result.rows.length === 0)
      return res.status(404).json({ error: "Card not found." });
    res.json({ success: true, message: "Card terminated." });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

/**
 * 6. SEND PAYMENT
 */
app.post("/api/send-payment", async (req, res) => {
  const client = await db.connect();

  try {
    const { amount, keycloakId, recipientId, type, cardId, providerName } =
      req.body;
    const paymentAmount = parseFloat(amount);

    if (!keycloakId || !amount || !type || !cardId) {
      return res.status(400).json({ error: "Missing required fields." });
    }

    await client.query("BEGIN");

    const senderLookup = await client.query(
      "SELECT id FROM users WHERE keycloak_id = $1 FOR UPDATE",
      [keycloakId]
    );
    if (senderLookup.rows.length === 0)
      throw { status: 404, message: "Sender not found" };
    const senderUuid = senderLookup.rows[0].id;

    const cardCheck = await client.query(
      "SELECT balance, status FROM cards WHERE id = $1 AND user_id = $2 FOR UPDATE",
      [cardId, senderUuid]
    );

    if (cardCheck.rows.length === 0)
      throw { status: 404, message: "Card not found" };
    if (cardCheck.rows[0].status !== "active")
      throw { status: 403, message: "Card is not active." };

    // Modify Users OWN DATA
    const currentCardBalance = parseFloat(cardCheck.rows[0].balance);
    if (currentCardBalance < paymentAmount)
      throw { status: 400, message: "Insufficient balance." };
    await client.query(
      "UPDATE cards SET balance = balance - $1 WHERE id = $2",
      [paymentAmount, cardId]
    );
    const insertQuery = `INSERT INTO transactions (user_id, card_id, type, amount, recipient_id, provider_name) VALUES ($1, $2, $3, $4, $5, $6) RETURNING *`;
    const senderResult = await client.query(insertQuery, [
      senderUuid,
      cardId,
      type,
      paymentAmount,
      recipientId,
      providerName,
    ]);

    if (type === "p2p_sent" && recipientId) {
      const recipientCardQuery = `
                    SELECT id 
                    FROM cards 
                    WHERE user_id = $1 
                    AND status != 'terminated' 
                    ORDER BY balance DESC 
                    LIMIT 1
                `;
      const recipientCardRes = await client.query(recipientCardQuery, [
        recipientId,
      ]);
      const recipientCardId =
        recipientCardRes.rows.length > 0 ? recipientCardRes.rows[0].id : null;

      if (recipientCardId) {
        // YES: Recipient exists and has a card
        // Update balance and insert transaction record
        console.log("✅ Card found in Database.: ", recipientCardId);
        await client.query(
          "UPDATE cards SET balance = balance + $1 WHERE id = $2",
          [paymentAmount, recipientCardId]
        );
        await client.query(insertQuery, [
          recipientId,
          recipientCardId,
          "p2p_received",
          paymentAmount,
          senderUuid,
          providerName,
        ]);
      } else {
        // NO: Recipient doesn't exist in our system or has no cards
        // Log the transaction as 'received' but with no card_id (pending/external)
        await client.query(insertQuery, [
          recipientId,
          null,
          "p2p_received",
          paymentAmount,
          senderUuid,
          providerName,
        ]);
      }
    }

    await client.query("COMMIT");
    res.status(201).json({ success: true, transaction: senderResult.rows[0] });
  } catch (err) {
    await client.query("ROLLBACK");
    res.status(err.status || 500).json({ error: err.message });
  } finally {
    client.release();
  }
});

/**
 * 1. GET CONTACTS
 * Fetches the list of contacts for a specific Keycloak ID,
 * joining with the 'users' table to get contact details.
 */
app.get("/api/contacts/:keycloakId", async (req, res) => {
  const { keycloakId } = req.params;
  console.log(`✅ MATCHED: GET /api/contacts for Keycloak ID: ${keycloakId}`);

  try {
    // Find internal UUID for the primary user
    const userLookup = await db.query(
      "SELECT id FROM users WHERE keycloak_id = $1",
      [keycloakId]
    );
    if (userLookup.rows.length === 0) {
      return res.status(404).json({ error: "User not found" });
    }
    const internalUuid = userLookup.rows[0].id;

    // Query contacts and join with users table to get the contact's information
    const contactsQuery = `
            SELECT 
                u.id as contact_uuid,
                u.email,
                u.phone_number,
                c.is_friend,
                c.is_favorite,
                c.last_contacted_at
            FROM contacts c
            JOIN users u ON c.contact_id = u.id
            WHERE c.user_id = $1
            ORDER BY c.is_favorite DESC, c.last_contacted_at DESC NULLS LAST;
        `;

    const result = await db.query(contactsQuery, [internalUuid]);
    res.json(result.rows);
  } catch (err) {
    console.error("❌ CONTACTS GET ERROR:", err.message);
    res.status(500).json({ error: err.message });
  }
});

/**
 * 2. ADD CONTACT
 * Adds a new relationship between the current user and a contact
 * using the contact's email or phone number.
 */
app.post("/api/contacts/add", async (req, res) => {
  const { keycloakId, contactIdentifier, isFavorite } = req.body;

  if (!keycloakId || !contactIdentifier) {
    return res
      .status(400)
      .json({
        error: "Missing required fields: keycloakId or contactIdentifier",
      });
  }

  try {
    // 1. Get internal UUID of the user adding the contact
    const userLookup = await db.query(
      "SELECT id FROM users WHERE keycloak_id = $1",
      [keycloakId]
    );
    if (userLookup.rows.length === 0) {
      return res.status(404).json({ error: "User not found" });
    }

    // 2. Find the contact user by email or phone_number
    const contactLookup = await db.query(
      "SELECT id FROM users WHERE email = $1 OR phone_number = $1",
      [contactIdentifier]
    );
    if (contactLookup.rows.length === 0)
      return res.status(404).json({ error: "Contact user not found" });

    const userId = userLookup.rows[0].id;
    const contactId = contactLookup.rows[0].id;

    if (userId === contactId) {
      return res
        .status(400)
        .json({ error: "You cannot add yourself as a contact" });
    }

    // 3. Insert into contacts table
    const insertQuery = `
            INSERT INTO contacts (user_id, contact_id, is_favorite, last_contacted_at)
            VALUES ($1, $2, $3, NOW())
            ON CONFLICT (user_id, contact_id) DO UPDATE 
            SET is_favorite = EXCLUDED.is_favorite, last_contacted_at = NOW()
            RETURNING *;
        `;

    const result = await db.query(insertQuery, [
      userId,
      contactId,
      isFavorite || false,
    ]);

    console.log(
      `✅ Contact added: ${contactIdentifier} for user ${keycloakId}`
    );
    res
      .status(201)
      .json({ message: "Contact added successfully", contact: result.rows[0] });
  } catch (err) {
    console.error("❌ CONTACTS ADD ERROR:", err.message);
    res.status(500).json({ error: err.message });
  }
});

app.use("/api/users", userRoutes);

app.get("/check-backend", (req, res) => {
  res.json({ status: "VERIFIED", message: "Backend connected to DB: MAXIM" });
});

const PORT = 3000;
app.listen(PORT, "0.0.0.0", () => {
  console.log(`🚀 Server listening on port ${PORT}`);
});
