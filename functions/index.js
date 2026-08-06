const { onRequest } = require("firebase-functions/v2/https");
const { GoogleGenerativeAI } = require("@google/generative-ai");

// ============================================
// RATE LIMITING - IP başına dakikada max istek
// ============================================
const RATE_LIMIT = 10; // Dakikada maksimum istek sayısı
const RATE_WINDOW = 60 * 1000; // 1 dakika (milisaniye)

// IP bazlı istek takibi (memory-based)
const requestCounts = new Map();

function isRateLimited(ip) {
  const now = Date.now();
  const windowStart = now - RATE_WINDOW;
  
  // Bu IP için kayıtları al
  let requests = requestCounts.get(ip) || [];
  
  // Eski kayıtları temizle (1 dakikadan eski)
  requests = requests.filter(timestamp => timestamp > windowStart);
  
  // Limit aşıldı mı?
  if (requests.length >= RATE_LIMIT) {
    return true; // Rate limited!
  }
  
  // Yeni isteği kaydet
  requests.push(now);
  requestCounts.set(ip, requests);
  
  return false; // OK, devam edebilir
}

// Her 5 dakikada bir eski kayıtları temizle (memory leak önleme)
setInterval(() => {
  const now = Date.now();
  const windowStart = now - RATE_WINDOW;
  
  for (const [ip, requests] of requestCounts.entries()) {
    const filtered = requests.filter(t => t > windowStart);
    if (filtered.length === 0) {
      requestCounts.delete(ip);
    } else {
      requestCounts.set(ip, filtered);
    }
  }
}, 5 * 60 * 1000);

// ============================================
// ANA FONKSİYON
// ============================================
exports.getGeminiResponse = onRequest(
  { 
    cors: true,
    secrets: ["GEMINI_API_KEY"],
    invoker: "public"
  }, 
  async (req, res) => {
  try {
      // IP adresini al
      const ip = req.headers['x-forwarded-for'] || req.ip || 'unknown';
      
      // Rate limit kontrolü
      if (isRateLimited(ip)) {
        console.warn(`Rate limit aşıldı: ${ip}`);
        return res.status(429).send({ 
          error: "Çok fazla istek gönderdiniz. Lütfen biraz bekleyin.",
          retryAfter: 60 // 60 saniye sonra tekrar dene
        });
      }

      const { prompt } = req.body;
    
    if (!prompt) {
      return res.status(400).send({ error: "Soru boş olamaz!" });
    }

      // Prompt uzunluk kontrolü (çok uzun sorgular için)
      if (prompt.length > 5000) {
        return res.status(400).send({ error: "Soru çok uzun!" });
      }

      // Secret'tan API key alıyoruz
      const genAI = new GoogleGenerativeAI(process.env.GEMINI_API_KEY);
      const model = genAI.getGenerativeModel({ model: "gemini-2.5-flash-lite" });

    const result = await model.generateContent(prompt);
    const responseText = result.response.text();

    res.status(200).send({ result: responseText });

  } catch (error) {
    console.error("Hata:", error);
    res.status(500).send({ error: "Sunucu hatası oluştu." });
  }
  }
);
