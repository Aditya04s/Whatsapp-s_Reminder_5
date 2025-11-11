# WhatsApp Booking System - Deployment Guide

## Prerequisites

- PostgreSQL database
- Twilio account with WhatsApp enabled
- (Optional) Google Sheets API credentials
- (Optional) Google reCAPTCHA keys

## Environment Variables

Copy `.env.example` to `.env` and configure:

### Required

```bash
# Database
DATABASE_URL=postgresql://user:password@host:5432/database

# Session Security (CRITICAL for production)
SESSION_SECRET=<generate-with-crypto.randomBytes(32).toString('hex')>

# Admin Authentication
ADMIN_EMAIL=admin@yourdomain.com
ADMIN_PASSWORD_HASH=<bcrypt-hash-of-your-password>

# Twilio WhatsApp
TWILIO_ACCOUNT_SID=ACxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
TWILIO_AUTH_TOKEN=your_auth_token_here
TWILIO_PHONE_NUMBER=whatsapp:+14155238886
```

### Optional

```bash
# Google Sheets Integration
GOOGLE_SHEET_ID=your_sheet_id
GOOGLE_SERVICE_ACCOUNT_KEY={"type":"service_account",...}

# reCAPTCHA
RECAPTCHA_SECRET_KEY=your_secret_key
VITE_RECAPTCHA_SITE_KEY=your_site_key

# Redis (for distributed rate limiting)
REDIS_URL=redis://user:password@host:6379
```

## Generate Secrets

### SESSION_SECRET
```bash
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

### ADMIN_PASSWORD_HASH
```bash
node -e "const bcrypt = require('bcryptjs'); bcrypt.hash('your-secure-password', 10).then(h => console.log(h));"
```

## Vercel Deployment

### 1. Build Configuration
```json
{
  "buildCommand": "npm run build",
  "outputDirectory": "dist",
  "installCommand": "npm install",
  "framework": null
}
```

### 2. Start Command
```bash
npm run start
```

### 3. Environment Variables
Add all variables from `.env.example` in Vercel dashboard:
- Settings → Environment Variables
- Add each variable for Production, Preview, and Development

### 4. Deploy
```bash
vercel --prod
```

## Render Deployment

### 1. Create New Web Service
- Connect GitHub repository
- Select Node.js environment

### 2. Build Settings
- **Build Command**: `npm run build`
- **Start Command**: `npm run start`
- **Node Version**: 20.x

### 3. Environment Variables
Add all required variables from `.env.example` in Render dashboard

### 4. Deploy
Render will automatically deploy on push to main branch

## Replit Deployment

### 1. Configure Secrets
- Open Secrets panel in Replit
- Add all required environment variables
- Secrets are automatically available as env vars

### 2. Database Setup
- Replit provides built-in PostgreSQL
- DATABASE_URL is automatically set
- Session storage works out of the box

### 3. Publish
- Click "Publish" button in Replit
- Application is automatically deployed
- HTTPS enabled by default

## Database Migration

The database schema is automatically synchronized using Drizzle ORM.

### First-time Setup
```bash
npm run db:push
```

This creates:
- `signups` table with all required fields
- `session` table for persistent sessions

### Schema Updates
After modifying `shared/schema.ts`:
```bash
npm run db:push
```

## Health Check

After deployment, verify the application:

```bash
curl https://your-domain.com/api/health
```

Expected response:
```json
{
  "status": "ok",
  "timestamp": "2025-11-11T12:43:11.541Z",
  "db": "ok",
  "twilio": "ok"
}
```

## Post-Deployment Checklist

- [ ] Verify `/api/health` returns 200 OK
- [ ] Test signup form creates records
- [ ] Confirm Twilio WhatsApp messages send successfully
- [ ] Verify admin login works
- [ ] Check admin dashboard loads signups
- [ ] Test CSV export functionality
- [ ] Confirm rate limiting is active (10 req/15min)
- [ ] Verify session persistence across server restarts

## Monitoring

### Key Metrics to Monitor
- `/api/health` endpoint uptime
- Database connection pool utilization
- Rate limit hit frequency
- Twilio API success/failure rates
- Session creation/destruction rates

### Logs to Watch
- `[TWILIO ERROR]` - Failed message delivery
- `[RATE LIMIT]` - IP abuse patterns
- `[DB TRANSACTION ERROR]` - Database issues
- `[LOGIN ERROR]` - Failed authentication attempts

## Scaling Considerations

### Horizontal Scaling
- Use Redis for distributed rate limiting
- Set REDIS_URL environment variable
- Rate limiter will automatically use Redis

### Database
- PostgreSQL connection pooling is configured
- Default pool size: 10 connections
- Adjust in `server/db.ts` if needed

### Session Storage
- Sessions stored in PostgreSQL (production-ready)
- Supports multiple server instances
- Auto-creates `session` table on first run

## Security Hardening

### Production Requirements
1. **MUST SET** `SESSION_SECRET` - Server exits without it
2. **MUST SET** `DATABASE_URL` - Required for persistence
3. **ENABLE HTTPS** - Automatic on Vercel/Render/Replit
4. **STRONG ADMIN PASSWORD** - Minimum 12 characters
5. **ENABLE reCAPTCHA** - For public-facing sites
6. **MONITOR RATE LIMITS** - Watch for abuse patterns

### Optional Enhancements
- Add IP whitelisting for admin routes
- Implement 2FA for admin accounts
- Add request ID tracking for debugging
- Set up automated backups of PostgreSQL

## Troubleshooting

### Server Won't Start
- Check `SESSION_SECRET` is set in production
- Verify `DATABASE_URL` is valid PostgreSQL connection string
- Confirm all required environment variables are present

### Twilio Messages Not Sending
- Verify `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN` are correct
- Check WhatsApp number format: `whatsapp:+1234567890`
- Review Twilio console for error details
- Check server logs for `[TWILIO ERROR]` messages

### Admin Login Fails
- Verify `ADMIN_EMAIL` matches login email exactly
- Test password hash with bcrypt.compare()
- Check cookies are enabled in browser
- Clear browser cookies and try again

### Rate Limiting Too Strict
Edit `server/middleware/rateLimit.ts`:
```typescript
max: 10,              // Increase this
windowMs: 15 * 60 * 1000,  // Adjust time window
```

## Support

For production issues:
1. Check `/api/health` endpoint
2. Review server logs for errors
3. Verify all environment variables are set
4. Test with curl commands from TESTING.md
