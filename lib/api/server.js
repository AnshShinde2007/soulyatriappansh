// server.js
const express = require("express");
const base64 = require("base-64");
const app = express();
const PORT = 3000;
require("dotenv").config();

app.get("/hume-token", async (req, res) => {
  const apiKey = "c4aAcnfPH7fOrnLBTdhbJrwcSiNGugFjT5MrpWe6Atw09I7n";
  const secretKey = "vQGyGbqi5qjhArI9eYXa34Yg4XwFG6M2HI4uGZmX8y843t89l1i9xA5LzwYDGGGP";
  const auth = base64.encode(`${apiKey}:${secretKey}`);

  const response = await fetch("https://api.hume.ai/oauth2-cc/token", {
    method: "POST",
    headers: {
      Authorization: `Basic ${auth}`,
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: "grant_type=client_credentials",
  });

  const data = await response.json();
  res.json({ token: data.access_token });
});

app.listen(PORT, () => {
  console.log(`Server running on http://localhost:${PORT}`);
});
