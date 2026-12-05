const mongoose = require('mongoose');

// Module 4: Vehicle Management & Digital Garage Schema
const vehicleSchema = new mongoose.Schema({
  user: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true
  },
  // Transport Mode: cycle, bike, car
  type: {
    type: String,
    enum: ['cycle', 'bike', 'car'],
    required: true,
    default: 'bike'
  },
  make: {
    type: String,
    required: true // e.g., Royal Enfield, KTM, Trek, Hyundai
  },
  model: {
    type: String,
    required: true // e.g., Himalayan 450, Duke 390, Creta
  },
  year: {
    type: Number
  },
  registrationNumber: {
    type: String,
    trim: true,
    uppercase: true // e.g., MH02CB1234 (Empty for bicycles)
  },
  engineCc: {
    type: Number // e.g., 350, 450, 1500
  },
  fuelType: {
    type: String,
    enum: ['petrol', 'diesel', 'electric', 'manual_pedal'],
    default: 'petrol'
  },
  // Document reminders & service records
  insurance: {
    policyNumber: { type: String, default: '' },
    provider: { type: String, default: '' },
    expiryDate: { type: Date }
  },
  pucExpiryDate: {
    type: Date
  },
  lastServiceDate: {
    type: Date
  },
  nextServiceDueKm: {
    type: Number,
    default: 0
  },
  isPrimary: {
    type: Boolean,
    default: true
  },
  createdAt: {
    type: Date,
    default: Date.now
  }
});

module.exports = mongoose.model('Vehicle', vehicleSchema);
