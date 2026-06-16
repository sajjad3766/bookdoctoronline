const express = require('express');
const os = require('os');
const { RtcTokenBuilder, RtcRole } = require('agora-token');

const app = express();
const PORT = 8080;

// Configuration (Pre-configured with your credentials)
const APP_ID = '31bcb3454d8a448c82a054b7d1428766';
const APP_CERTIFICATE = '1b8c6258e39d4f6fa068105dc95c42e4';

// Route used by the mobile app to fetch a secure RTC token
app.get('/rtc/:channel/publisher/uid/:uid', (req, res) => {
  const channelName = req.params.channel;
  const uid = parseInt(req.params.uid) || 0;
  const role = RtcRole.PUBLISHER;
  const expirationTimeInSeconds = 3600;
  const currentTimestamp = Math.floor(Date.now() / 1000);
  const privilegeExpiredTs = currentTimestamp + expirationTimeInSeconds;

  try {
    const token = RtcTokenBuilder.buildTokenWithUid(
      APP_ID,
      APP_CERTIFICATE,
      channelName,
      uid,
      role,
      privilegeExpiredTs
    );
    console.log(`Generated token for channel "${channelName}" and UID ${uid}`);
    return res.json({ rtcToken: token });
  } catch (err) {
    console.error('Error generating token:', err);
    return res.status(500).json({ error: err.message });
  }
});

// Helper to determine the PC's network IP addresses
function getLocalIpAddresses() {
  const interfaces = os.networkInterfaces();
  const addresses = [];
  for (const name of Object.keys(interfaces)) {
    for (const net of interfaces[name]) {
      if (net.family === 'IPv4' && !net.internal) {
        addresses.push(net.address);
      }
    }
  }
  return addresses;
}

app.listen(PORT, '0.0.0.0', () => {
  console.log(`==================================================`);
  console.log(`Agora Token Server is running on port ${PORT}!`);
  console.log(`==================================================`);
  console.log(`Local network URL to copy to your app_constants.dart:`);
  
  const localIps = getLocalIpAddresses();
  if (localIps.length > 0) {
    localIps.forEach(ip => {
      console.log(`👉 http://${ip}:${PORT}`);
    });
  } else {
    console.log(`👉 http://localhost:${PORT} (Only works for simulators/browsers on this PC)`);
  }
  console.log(`==================================================`);
  console.log(`Make sure your devices are on the same Wi-Fi network!`);
});
