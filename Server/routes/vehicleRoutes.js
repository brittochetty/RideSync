const express = require('express');
const mongoose = require('mongoose');
const router = express.Router();
const Vehicle = require('../models/Vehicle');
const { protect } = require('../middleware/authMiddleware');

const ALLOWED_TYPES = ['cycle', 'bike', 'car'];
const ALLOWED_FUELS = ['petrol', 'diesel', 'electric', 'manual_pedal'];

/**
 * Parses an optional valid date; returns undefined for empty strings.
 */
function parseOptionalDate(value) {
  if (!value || typeof value !== 'string' || value.trim() === '') {
    return undefined;
  }
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? undefined : date;
}

/**
 * Whitelists and sanitizes vehicle fields for create/update operations.
 * Prevents mass assignment of `user`, `_id`, or `createdAt`.
 */
function sanitizeVehiclePayload(body, { isCreate = false } = {}) {
  const data = {};

  if (body.type !== undefined) {
    if (!ALLOWED_TYPES.includes(body.type)) {
      throw new Error(`Invalid vehicle type. Allowed: ${ALLOWED_TYPES.join(', ')}`);
    }
    data.type = body.type;
  } else if (isCreate) {
    data.type = 'bike';
  }

  if (body.make !== undefined) data.make = String(body.make).trim();
  if (body.model !== undefined) data.model = String(body.model).trim();

  if (body.registrationNumber !== undefined) {
    data.registrationNumber = String(body.registrationNumber).trim().toUpperCase();
  } else if (isCreate) {
    data.registrationNumber = '';
  }

  if (body.fuelType !== undefined) {
    if (!ALLOWED_FUELS.includes(body.fuelType)) {
      throw new Error(`Invalid fuel type. Allowed: ${ALLOWED_FUELS.join(', ')}`);
    }
    data.fuelType = body.fuelType;
  } else if (isCreate) {
    data.fuelType = data.type === 'cycle' ? 'manual_pedal' : 'petrol';
  }

  if (body.year !== undefined && body.year !== '' && !Number.isNaN(Number(body.year))) {
    data.year = Number(body.year);
  }
  if (body.engineCc !== undefined && body.engineCc !== '' && !Number.isNaN(Number(body.engineCc))) {
    data.engineCc = Number(body.engineCc);
  }
  if (body.nextServiceDueKm !== undefined && body.nextServiceDueKm !== '' && !Number.isNaN(Number(body.nextServiceDueKm))) {
    data.nextServiceDueKm = Number(body.nextServiceDueKm);
  }

  const pucDate = parseOptionalDate(body.pucExpiryDate);
  if (pucDate) data.pucExpiryDate = pucDate;

  const serviceDate = parseOptionalDate(body.lastServiceDate);
  if (serviceDate) data.lastServiceDate = serviceDate;

  if (body.insurance && typeof body.insurance === 'object') {
    data.insurance = {
      policyNumber: String(body.insurance.policyNumber || '').trim(),
      provider: String(body.insurance.provider || '').trim()
    };
    const insDate = parseOptionalDate(body.insurance.expiryDate);
    if (insDate) data.insurance.expiryDate = insDate;
  }

  if (body.isPrimary !== undefined) {
    data.isPrimary = Boolean(body.isPrimary);
  }

  return data;
}

// ==========================================
// MODULE 4: VEHICLE MANAGEMENT & GARAGE APIS
// ==========================================

// 1. GET ALL VEHICLES IN USER'S GARAGE (Primary first, then newest)
router.get('/', protect, async (req, res) => {
  try {
    const vehicles = await Vehicle.find({ user: req.user._id }).sort({
      isPrimary: -1,
      createdAt: -1
    });
    res.json(vehicles);
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 2. ADD A NEW VEHICLE TO GARAGE
router.post('/', protect, async (req, res) => {
  try {
    const { make, model } = req.body;
    if (!make || !String(make).trim() || !model || !String(model).trim()) {
      return res.status(400).json({ message: 'Vehicle make and model are required' });
    }

    let sanitizedData;
    try {
      sanitizedData = sanitizeVehiclePayload(req.body, { isCreate: true });
    } catch (validationErr) {
      return res.status(400).json({ message: validationErr.message });
    }

    // Prevent duplicate registration plates for the same user
    if (sanitizedData.registrationNumber) {
      const duplicate = await Vehicle.findOne({
        user: req.user._id,
        registrationNumber: sanitizedData.registrationNumber
      });
      if (duplicate) {
        return res.status(409).json({
          message: `Vehicle ${sanitizedData.registrationNumber} is already in your garage`
        });
      }
    }

    // Auto-set first vehicle as primary if user has none yet
    const existingCount = await Vehicle.countDocuments({ user: req.user._id });
    if (existingCount === 0) {
      sanitizedData.isPrimary = true;
    } else if (sanitizedData.isPrimary) {
      await Vehicle.updateMany({ user: req.user._id }, { isPrimary: false });
    } else {
      sanitizedData.isPrimary = false;
    }

    sanitizedData.user = req.user._id;
    const vehicle = await Vehicle.create(sanitizedData);

    res.status(201).json({ message: 'Vehicle added to garage!', vehicle });
  } catch (error) {
    res.status(500).json({ message: error.message || 'Server error', error: error.message });
  }
});

// 3. UPDATE VEHICLE DETAILS / SERVICE RECORDS
router.put('/:id', protect, async (req, res) => {
  try {
    if (!mongoose.isValidObjectId(req.params.id)) {
      return res.status(400).json({ message: 'Invalid vehicle ID' });
    }

    const vehicle = await Vehicle.findOne({ _id: req.params.id, user: req.user._id });
    if (!vehicle) {
      return res.status(404).json({ message: 'Vehicle not found' });
    }

    let updates;
    try {
      updates = sanitizeVehiclePayload(req.body, { isCreate: false });
    } catch (validationErr) {
      return res.status(400).json({ message: validationErr.message });
    }

    if (updates.make !== undefined && !updates.make) {
      return res.status(400).json({ message: 'Vehicle make cannot be empty' });
    }
    if (updates.model !== undefined && !updates.model) {
      return res.status(400).json({ message: 'Vehicle model cannot be empty' });
    }

    // Check duplicate plate if changed
    if (
      updates.registrationNumber &&
      updates.registrationNumber !== vehicle.registrationNumber
    ) {
      const duplicate = await Vehicle.findOne({
        user: req.user._id,
        registrationNumber: updates.registrationNumber,
        _id: { $ne: vehicle._id }
      });
      if (duplicate) {
        return res.status(409).json({
          message: `Vehicle ${updates.registrationNumber} is already in your garage`
        });
      }
    }

    // If promoting this vehicle to primary, clear previous primary flag
    if (updates.isPrimary === true) {
      await Vehicle.updateMany(
        { user: req.user._id, _id: { $ne: vehicle._id } },
        { isPrimary: false }
      );
    }

    Object.assign(vehicle, updates);
    await vehicle.save();

    res.json({ message: 'Vehicle updated successfully', vehicle });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 4. DELETE A VEHICLE FROM GARAGE
router.delete('/:id', protect, async (req, res) => {
  try {
    if (!mongoose.isValidObjectId(req.params.id)) {
      return res.status(400).json({ message: 'Invalid vehicle ID' });
    }

    const vehicle = await Vehicle.findOne({ _id: req.params.id, user: req.user._id });
    if (!vehicle) {
      return res.status(404).json({ message: 'Vehicle not found' });
    }

    const wasPrimary = vehicle.isPrimary;
    await vehicle.deleteOne();

    // Promote newest remaining vehicle if primary was deleted
    if (wasPrimary) {
      const nextVehicle = await Vehicle.findOne({ user: req.user._id }).sort({ createdAt: -1 });
      if (nextVehicle) {
        nextVehicle.isPrimary = true;
        await nextVehicle.save();
      }
    }

    res.json({ message: 'Vehicle removed from garage' });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 5. VEHICLE SPECS CATALOG API (Open vehicle catalog for instant auto-complete)
router.get('/specs-catalog', async (req, res) => {
  const { type, query } = req.query;

  // Curated open database of popular touring machines in India
  const catalog = [
    // BIKES
    { type: 'bike', make: 'Royal Enfield', model: 'Himalayan 450', engineCc: 452, fuelTankLiters: 17, category: 'Adventure Touring' },
    { type: 'bike', make: 'Royal Enfield', model: 'Classic 350', engineCc: 349, fuelTankLiters: 13, category: 'Cruiser' },
    { type: 'bike', make: 'Royal Enfield', model: 'Interceptor 650', engineCc: 648, fuelTankLiters: 13.7, category: 'Twin Roadster' },
    { type: 'bike', make: 'KTM', model: '390 Adventure', engineCc: 373, fuelTankLiters: 14.5, category: 'Adventure Touring' },
    { type: 'bike', make: 'KTM', model: 'Duke 390', engineCc: 399, fuelTankLiters: 15, category: 'Naked Street' },
    { type: 'bike', make: 'BMW', model: 'G 310 GS', engineCc: 313, fuelTankLiters: 11, category: 'Adventure' },
    { type: 'bike', make: 'Triumph', model: 'Scrambler 400X', engineCc: 398, fuelTankLiters: 13, category: 'Scrambler' },
    { type: 'bike', make: 'Yamaha', model: 'Aerox 155', engineCc: 155, fuelTankLiters: 5.5, category: 'Maxi Scooter' },

    // CYCLES
    { type: 'cycle', make: 'Trek', model: 'Marlin 7', engineCc: 0, fuelTankLiters: 0, category: 'Mountain Bike' },
    { type: 'cycle', make: 'Giant', model: 'Escape 3', engineCc: 0, fuelTankLiters: 0, category: 'Hybrid City/Tour' },
    { type: 'cycle', make: 'Firefox', model: 'Road Runner Pro', engineCc: 0, fuelTankLiters: 0, category: 'Gravel Road' },

    // CARS
    { type: 'car', make: 'Mahindra', model: 'Thar 4x4', engineCc: 2184, fuelTankLiters: 57, category: 'Off-Road SUV' },
    { type: 'car', make: 'Tata', model: 'Safari Adventure', engineCc: 1956, fuelTankLiters: 50, category: 'Touring SUV' },
    { type: 'car', make: 'Hyundai', model: 'Creta', engineCc: 1497, fuelTankLiters: 50, category: 'Compact SUV' }
  ];

  let results = catalog;
  if (type) {
    results = results.filter(item => item.type === type.toLowerCase());
  }
  if (query) {
    const q = query.toLowerCase();
    results = results.filter(item =>
      item.make.toLowerCase().includes(q) || item.model.toLowerCase().includes(q)
    );
  }

  res.json(results);
});

module.exports = router;
