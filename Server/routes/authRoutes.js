const crypto = require('crypto');
const nodemailer = require('nodemailer');
const express = require('express');
const router = express.Router();
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const Vehicle = require('../models/Vehicle');
const { protect } = require('../middleware/authMiddleware');

// REGISTER
router.post('/register', async (req, res) => {
  const { name, email, password } = req.body;

  try {
    const userExists = await User.findOne({ email });
    if (userExists) {
      return res.status(400).json({ message: 'User already exists' });
    }

    const salt = await bcrypt.genSalt(10);
    const hashedPassword = await bcrypt.hash(password, salt);

    const user = await User.create({
      name,
      email,
      password: hashedPassword
    });

    const token = jwt.sign(
      { id: user._id },
      process.env.JWT_SECRET,
      { expiresIn: '7d' }
    );

    res.status(201).json({
      message: 'User registered successfully',
      token,
      user: {
        id: user._id,
        name: user.name,
        email: user.email,
        bloodGroup: user.bloodGroup,
        emergencyContact: user.emergencyContact,
        riderProfile: user.riderProfile
      }
    });

  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// LOGIN
router.post('/login', async (req, res) => {
  const { email, password } = req.body;

  try {
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(400).json({ message: 'Invalid email or password' });
    }

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      return res.status(400).json({ message: 'Invalid email or password' });
    }

    const token = jwt.sign(
      { id: user._id },
      process.env.JWT_SECRET,
      { expiresIn: '7d' }
    );

    res.json({
      message: 'Login successful',
      token,
      user: {
        id: user._id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        bloodGroup: user.bloodGroup,
        emergencyContact: user.emergencyContact,
        riderProfile: user.riderProfile
      }
    });

  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// FORGOT PASSWORD
router.post('/forgot-password', async (req, res) => {
  const { email } = req.body;

  try {
    const user = await User.findOne({ email });

    if (!user) {
      return res.status(404).json({ message: 'No account with that email found' });
    }

    // Generate reset token
    const resetToken = crypto.randomBytes(20).toString('hex');

    // Save token and expiry to user
    user.resetPasswordToken = resetToken;
    user.resetPasswordExpire = Date.now() + 3600000; // 1 hour
    await user.save();

    // Create reset URL (uses query param so static hosts like GitHub Pages don't 404)
    const frontendUrl = process.env.FRONTEND_URL || 'http://localhost:3000';
    const resetUrl = `${frontendUrl}/?resetToken=${resetToken}`;
    const emailHtml = `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
        <h2 style="color: #FFCD00;">🏍️ RideSync Password Reset</h2>
        <p>Hi ${user.name},</p>
        <p>You requested to reset your password. Click the button below:</p>
        <a href="${resetUrl}" style="
          background-color: #FFCD00;
          color: black;
          padding: 12px 24px;
          text-decoration: none;
          border-radius: 8px;
          display: inline-block;
          margin: 16px 0;
          font-weight: bold;
        ">Reset My Password</a>
        <p>This link expires in <strong>1 hour</strong>.</p>
        <p>If you didn't request this, ignore this email.</p>
        <hr/>
        <p style="color: #666; font-size: 12px;">RideSync — Ride Together. Stay Connected.</p>
      </div>
    `;

    // Priority 1: Brevo HTTPS API (Works reliably on Render Cloud without SMTP port blocks)
    if (process.env.BREVO_API_KEY) {
      const senderEmail = process.env.EMAIL_SENDER || process.env.EMAIL_USER || 'brittochetty9@gmail.com';
      const brevoRes = await fetch('https://api.brevo.com/v3/smtp/email', {
        method: 'POST',
        headers: {
          'accept': 'application/json',
          'api-key': process.env.BREVO_API_KEY,
          'content-type': 'application/json'
        },
        body: JSON.stringify({
          sender: { name: 'RideSync', email: senderEmail },
          to: [{ email: user.email, name: user.name }],
          subject: 'RideSync — Password Reset Request',
          htmlContent: emailHtml
        })
      });

      if (!brevoRes.ok) {
        const errBody = await brevoRes.text();
        throw new Error(`Brevo email failed (${brevoRes.status}): ${errBody}`);
      }

      return res.json({ message: 'Password reset email sent!' });
    }

    // Priority 2: Localhost Gmail SMTP Delivery via Nodemailer
    if (process.env.EMAIL_USER && process.env.EMAIL_PASS) {
      const transporter = nodemailer.createTransport({
        service: 'gmail',
        auth: {
          user: process.env.EMAIL_USER,
          pass: process.env.EMAIL_PASS
        }
      });

      await transporter.sendMail({
        from: process.env.EMAIL_USER,
        to: user.email,
        subject: 'RideSync — Password Reset Request',
        html: emailHtml
      });
      return res.json({ message: 'Password reset email sent!' });
    }

    // Priority 3: Development Console Fallback
    console.log('\n============================================================');
    console.log('📧 [DEV EMAIL SIMULATOR] Password Reset Requested');
    console.log(`To: ${user.email} (${user.name})`);
    console.log(`Reset Token: ${resetToken}`);
    console.log(`Reset Link: ${resetUrl}`);
    console.log('Expires in: 1 Hour');
    console.log('============================================================\n');

    return res.json({
      message: 'Password reset link sent to your email (Logged in Dev Console)',
      devResetToken: resetToken
    });

  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// RESET PASSWORD
router.post('/reset-password/:token', async (req, res) => {
  const { password } = req.body;

  try {
    const user = await User.findOne({
      resetPasswordToken: req.params.token,
      resetPasswordExpire: { $gt: Date.now() }
    });

    if (!user) {
      return res.status(400).json({ message: 'Invalid or expired reset token' });
    }

    const salt = await bcrypt.genSalt(10);
    user.password = await bcrypt.hash(password, salt);
    user.resetPasswordToken = undefined;
    user.resetPasswordExpire = undefined;
    await user.save();

    res.json({ message: 'Password reset successful! Please login.' });

  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// ==========================================
// MODULE 2: USER & PORTFOLIO MANAGEMENT
// ==========================================

// GET USER PORTFOLIO / PROFILE
router.get('/profile', protect, async (req, res) => {
  try {
    const user = await User.findById(req.user._id).select('-password');
    const vehicles = await Vehicle.find({ user: req.user._id });

    res.json({
      user,
      vehicles,
      stats: {
        totalRides: user.riderProfile?.totalRidesCount || 0,
        totalKm: user.riderProfile?.totalDistanceKm || 0,
        level: user.riderProfile?.experienceLevel || 'intermediate'
      }
    });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// UPDATE USER PORTFOLIO / EMERGENCY DETAILS
router.put('/profile', protect, async (req, res) => {
  try {
    console.log('Profile update request body:', JSON.stringify(req.body));
    console.log('User ID from token:', req.user._id);

    // Extract expected fields from request body. The client should send
    // an object `emergencyContact` with `name`, `phone`, and `relation` keys.
    const {
      name,
      phone,
      address,
      gender,
      bloodGroup,
      emergencyContact,
      bio,
      experienceLevel
    } = req.body;

    // Basic validation: ensure emergencyContact, if provided, is an object.
    if (emergencyContact && typeof emergencyContact !== 'object') {
      return res.status(400).json({ message: 'Invalid emergencyContact format' });
    }

    // Optional: enforce that provided fields are strings (allow empty strings).
    if (emergencyContact) {
      const { name: ecName, phone: ecPhone, relation: ecRelation } = emergencyContact;
      if (ecName === undefined || ecPhone === undefined || ecRelation === undefined) {
        return res.status(400).json({ message: 'Emergency contact must include name, phone, and relation' });
      }
    }

    // IMPORTANT: protect middleware selects '-password', so we must fetch a fresh
    // full writable document here to avoid Mongoose validation issues on save()
    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    if (name && name.trim()) user.name = name.trim();
    if (phone !== undefined) user.phone = phone || '';
    if (address !== undefined) user.address = address || '';
    if (gender) user.gender = gender;
    if (bloodGroup) user.bloodGroup = bloodGroup;

    // Safely initialize emergencyContact if missing
    if (!user.emergencyContact) {
      user.emergencyContact = { name: '', phone: '', relation: '' };
    }
    if (emergencyContact && typeof emergencyContact === 'object') {
      user.emergencyContact.name = emergencyContact.name || '';
      user.emergencyContact.phone = emergencyContact.phone || '';
      user.emergencyContact.relation = emergencyContact.relation || '';
    }

    // Safely initialize riderProfile if missing
    if (!user.riderProfile) {
      user.riderProfile = {
        experienceLevel: 'intermediate',
        totalDistanceKm: 0,
        totalRidesCount: 0,
        bio: ''
      };
    }
    if (bio !== undefined) user.riderProfile.bio = bio;
    if (experienceLevel) user.riderProfile.experienceLevel = experienceLevel;

    // Tell Mongoose these nested fields changed (required for mixed/nested objects)
    user.markModified('emergencyContact');
    user.markModified('riderProfile');

    await user.save();

    console.log('Profile saved successfully for:', user.email);

    res.json({
      message: 'Profile updated successfully',
      user: {
        id: user._id,
        name: user.name,
        email: user.email,
        phone: user.phone || '',
        address: user.address || '',
        gender: user.gender || 'Prefer not to say',
        bloodGroup: user.bloodGroup || 'Unknown',
        emergencyContact: {
          name: user.emergencyContact?.name || '',
          phone: user.emergencyContact?.phone || '',
          relation: user.emergencyContact?.relation || ''
        },
        riderProfile: {
          experienceLevel: user.riderProfile?.experienceLevel || 'intermediate',
          totalDistanceKm: user.riderProfile?.totalDistanceKm || 0,
          totalRidesCount: user.riderProfile?.totalRidesCount || 0,
          bio: user.riderProfile?.bio || ''
        }
      }
    });
  } catch (error) {
    console.error('Profile update error:', error.message);
    console.error('Full error:', error);
    res.status(500).json({ message: 'Update failed: ' + error.message });
  }
});

module.exports = router;
