const express = require('express');
const router = express.Router();
const Ride = require('../models/Ride');
const { protect } = require('../middleware/authMiddleware');

// ==========================================
// MODULE 3: RIDE & CONVOY MANAGEMENT
// ==========================================

// CREATE A RIDE (CYCLE, BIKE, CAR)
router.post('/create', protect, async (req, res) => {
  const { destination, title, mode } = req.body;

  try {
    const rideCode = Math.random().toString(36).substring(2, 8).toUpperCase();

    // Mode-specific straggler thresholds:
    // Cycle: 1 km | Bike: 5 km | Car: 8 km
    let threshold = 5.0;
    const selectedMode = mode ? mode.toLowerCase() : 'bike';
    if (selectedMode === 'cycle') threshold = 1.0;
    if (selectedMode === 'car') threshold = 8.0;

    const ride = await Ride.create({
      rideCode,
      title: title || `${selectedMode.toUpperCase()} Convoy Tour`,
      createdBy: req.user._id,
      mode: selectedMode,
      stragglerThresholdKm: threshold,
      destination,
      riders: [{
        user: req.user._id,
        name: req.user.name,
        role: 'leader',
        location: { latitude: 0, longitude: 0 }
      }]
    });

    res.status(201).json({
      message: 'Ride created successfully',
      rideCode: ride.rideCode,
      ride
    });

  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// JOIN A RIDE
router.post('/join', protect, async (req, res) => {
  const { rideCode } = req.body;

  try {
    const ride = await Ride.findOne({ rideCode: rideCode.toUpperCase() });

    if (!ride) {
      return res.status(404).json({ message: 'Ride not found' });
    }

    const alreadyJoined = ride.riders.find(
      r => r.user && r.user.toString() === req.user._id.toString()
    );

    if (alreadyJoined) {
      return res.status(400).json({ message: 'Already in this ride' });
    }

    ride.riders.push({
      user: req.user._id,
      name: req.user.name,
      role: 'member',
      location: { latitude: 0, longitude: 0 }
    });

    await ride.save();

    res.json({ message: 'Joined ride successfully', ride });

  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// FAMILY WATCH ROUTE — No auth required (Zero-login guest tracking)
router.get('/watch/:rideCode', async (req, res) => {
  try {
    const ride = await Ride.findOne({ 
      rideCode: req.params.rideCode.toUpperCase() 
    }).populate('riders.user', 'name');

    if (!ride) {
      return res.status(404).json({ message: 'Ride not found' });
    }

    res.json({
      rideCode: ride.rideCode,
      title: ride.title,
      mode: ride.mode,
      stragglerThresholdKm: ride.stragglerThresholdKm,
      destination: ride.destination,
      status: ride.status,
      riders: ride.riders.map(r => ({
        name: r.name || r.user?.name || 'Rider',
        role: r.role || 'member',
        location: r.location,
        speed: r.speed || 0,
        batteryLevel: r.batteryLevel || 100
      }))
    });
  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// GET RIDE DETAILS
router.get('/:rideCode', protect, async (req, res) => {
  try {
    const ride = await Ride.findOne({ rideCode: req.params.rideCode.toUpperCase() })
      .populate('riders.user', 'name email phone bloodGroup');

    if (!ride) {
      return res.status(404).json({ message: 'Ride not found' });
    }

    res.json(ride);

  } catch (error) {
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

module.exports = router;
