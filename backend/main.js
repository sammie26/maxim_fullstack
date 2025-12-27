// const {Client} = require('pg');
// const express = require('express');

// const app = express();
// app.use(express.json());

// const con=new Client({
//     user: "postgres",
//     host: "localhost",
//     database: 'MAXIM',
//     password: 'sama123',
//     port: 5432,
// });

// con.connect().then(() => {
//     console.log("Connected to the database successfully.");
// }).catch(err => {
//     console.error("Connection error", err.stack);
// });

// app.post('/postData', (req, res) => {
// const{name,id}=req.body;
// const insertQuery = 'INSERT INTO users (name, id) VALUES ($1, $2)';
// con.query(insertQuery, [name, id])
//     .then(() => {
//         res.status(200).send('Data inserted successfully');
//     })
//     .catch(err => {
//         console.error('Error inserting data', err.stack);
//         res.status(500).send('Error inserting data');
//     });

// })

// app.listen(3000, () => {
//     console.log('Server is running on port 3000');
// });
