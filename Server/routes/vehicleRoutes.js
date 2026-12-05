const express = require('express');
const router = express.Router();
const Vehicle = require('../models/Vehicle');
const { protect } = require('../middleware/authMiddleware');

// ==========================================
// MODULE 4: VEHICLE MANAGEMENT & GARAGE APIS
// ==========================================

// 1. GET ALL VEHICLES IN USER'S GARAGE
router.get('/', protect, async (req, res) => {
  try {
    const vehicles = await Vehicle.find({ user: req.user._id }).sort({ createdAt: -1 });
    res.json(vehicles);
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 2. ADD A NEW VEHICLE TO GARAGE
router.post('/', protect, async (req, res) => {
  try {
    const {
      type,
      make,
      model,
      year,
      registrationNumber,
      engineCc,
      fuelType,
      insurance,
      pucExpiryDate,
      lastServiceDate,
      nextServiceDueKm,
      isPrimary
    } = req.body;

    // Basic validation – make & model are mandatory for any vehicle
    if (!make || !model) {
      return res.status(400).json({ message: 'Vehicle make and model are required' });
    }
    // Optional: enforce a known type if provided
    const allowedTypes = ['cycle', 'bike', 'car'];
    if (type && !allowedTypes.includes(type)) {
      return res.status(400).json({ message: `Invalid vehicle type. Allowed: ${allowedTypes.join(', ')}` });
    }

    // If marked as primary, reset any previous primary vehicles for this user
    if (isPrimary) {
      await Vehicle.updateMany({ user: req.user._id }, { isPrimary: false });
    }

    // Sanitize dates and numbers so empty strings from form don't fail Mongoose validation
    const sanitizedVehicleData = {
      user: req.user._id,
      type: type || 'bike',
      make: make.trim(),
      model: model.trim(),
      registrationNumber: registrationNumber ? registrationNumber.trim().toUpperCase() : '',
      fuelType: fuelType || 'petrol',
      isPrimary: isPrimary !== undefined ? Boolean(isPrimary) : false
    };

    if (year && !isNaN(year)) sanitizedVehicleData.year = Number(year);
    if (engineCc !== undefined && engineCc !== '' && !isNaN(engineCc)) sanitizedVehicleData.engineCc = Number(engineCc);
    if (nextServiceDueKm !== undefined && nextServiceDueKm !== '' && !isNaN(nextServiceDueKm)) sanitizedVehicleData.nextServiceDueKm = Number(nextServiceDueKm);

    if (pucExpiryDate && pucExpiryDate.trim && pucExpiryDate.trim() !== '') {
      sanitizedVehicleData.pucExpiryDate = new Date(pucExpiryDate);
    }
    if (lastServiceDate && lastServiceDate.trim && lastServiceDate.trim() !== '') {
      sanitizedVehicleData.lastServiceDate = new Date(lastServiceDate);
    }

    if (insurance && typeof insurance === 'object') {
      sanitizedVehicleData.insurance = {
        policyNumber: insurance.policyNumber || '',
        provider: insurance.provider || ''
      };
      if (insurance.expiryDate && insurance.expiryDate.trim && insurance.expiryDate.trim() !== '') {
        sanitizedVehicleData.insurance.expiryDate = new Date(insurance.expiryDate);
      }
    }

    const vehicle = await Vehicle.create(sanitizedVehicleData);

    res.status(201).json({ message: 'Vehicle added to garage!', vehicle });
  } catch (error) {
    // Mongoose validation errors provide a useful message field
    const msg = error.message || 'Server error';
    res.status(500).json({ message: msg, error: error.message });
  }
});

// 3. UPDATE VEHICLE DETAILS / SERVICE RECORDS
router.put('/:id', protect, async (req, res) => {
  try {
    const vehicle = await Vehicle.findOne({ _id: req.params.id, user: req.user._id });
    if (!vehicle) {
      return res.status(404).json({ message: 'Vehicle not found' });
    }

    Object.assign(vehicle, req.body);
    await vehicle.save();

    res.json({ message: 'Vehicle updated successfully', vehicle });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 4. DELETE A VEHICLE FROM GARAGE
router.delete('/:id', protect, async (req, res) => {
  try {
    const vehicle = await Vehicle.findOne({ _id: req.params.id, user: req.user._id });
    if (!vehicle) {
      return res.status(404).json({ message: 'Vehicle not found' });
    }

    await vehicle.deleteOne();
    res.json({ message: 'Vehicle removed from garage' });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// 5. RESEARCH 2: VEHICLE SPECS CATALOG API (Open vehicle catalog for instant auto-complete)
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
