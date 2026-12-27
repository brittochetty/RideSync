const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/authMiddleware');

// Cached Mappls OAuth2 token (auto-refreshed before 24h expiry)
let mapplsTokenCache = { token: null, expiresAt: 0 };

function hasMapplsCredentials() {
  return Boolean(
    process.env.MAPPLS_CLIENT_ID && process.env.MAPPLS_CLIENT_SECRET
  );
}

/**
 * Fetches or returns cached MapmyIndia (Mappls) OAuth 2.0 access token.
 */
async function getMapplsAccessToken() {
  const now = Date.now();
  if (mapplsTokenCache.token && now < mapplsTokenCache.expiresAt - 60000) {
    return mapplsTokenCache.token;
  }

  const body = new URLSearchParams({
    grant_type: 'client_credentials',
    client_id: process.env.MAPPLS_CLIENT_ID,
    client_secret: process.env.MAPPLS_CLIENT_SECRET
  });

  const res = await fetch('https://outpost.mappls.com/api/security/oauth/token', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded',
      Accept: 'application/json'
    },
    body: body.toString()
  });

  if (!res.ok) {
    throw new Error(`Mappls OAuth failed (${res.status})`);
  }

  const data = await res.json();
  mapplsTokenCache = {
    token: data.access_token,
    expiresAt: now + (Number(data.expires_in) || 86400) * 1000
  };
  return mapplsTokenCache.token;
}

/**
 * Formats OSRM maneuver into a clean human-readable turn instruction.
 */
function formatOsrmStep(step) {
  const maneuver = step.maneuver || {};
  const type = maneuver.type || 'continue';
  const modifier = maneuver.modifier ? ` ${maneuver.modifier}` : '';
  const road = step.name && step.name.trim() ? ` onto ${step.name}` : '';

  if (type === 'arrive') return 'Arrive at destination';
  if (type === 'depart') return `Head${modifier}${road}`;
  return `${type[0].toUpperCase()}${type.slice(1)}${modifier}${road}`;
}

// ==========================================
// MAPS PROXY (MAPPLS READY + OSRM FALLBACK)
// ==========================================

// 1. PLACE SEARCH / AUTOCOMPLETE
router.get('/search', protect, async (req, res) => {
  try {
    const query = String(req.query.query || '').trim();
    if (query.length < 2) {
      return res.json([]);
    }

    // Use Mappls Autosuggest if credentials are configured
    if (hasMapplsCredentials()) {
      try {
        const token = await getMapplsAccessToken();
        const url = `https://atlas.mappls.com/api/places/search/json?query=${encodeURIComponent(query)}&region=IND`;
        const mapplsRes = await fetch(url, {
          headers: { Authorization: `bearer ${token}` }
        });
        if (mapplsRes.ok) {
          const data = await mapplsRes.json();
          const locs = (data.suggestedLocations || [])
            .filter((item) => item.latitude && item.longitude)
            .slice(0, 6)
            .map((item) => ({
              name: item.placeName || query,
              address: item.placeAddress || '',
              latitude: Number(item.latitude),
              longitude: Number(item.longitude),
              provider: 'mappls'
            }));
          if (locs.length > 0) return res.json(locs);
        }
      } catch (_) {
        // Fall through cleanly to Nominatim fallback
      }
    }

    // Free Nominatim fallback (India-biased)
    const nomUrl = `https://nominatim.openstreetmap.org/search?format=jsonv2&countrycodes=in&limit=6&q=${encodeURIComponent(query)}`;
    const nomRes = await fetch(nomUrl, {
      headers: {
        Accept: 'application/json',
        'User-Agent': 'RideSyncApp/1.0'
      }
    });
    if (!nomRes.ok) {
      return res.status(502).json({ message: 'Place search unavailable' });
    }
    const nomData = await nomRes.json();
    const results = (Array.isArray(nomData) ? nomData : []).map((item) => ({
      name: String(item.display_name || '').split(',')[0].trim(),
      address: String(item.display_name || ''),
      latitude: Number(item.lat),
      longitude: Number(item.lon),
      provider: 'osm'
    }));

    res.json(results);
  } catch (error) {
    res.status(500).json({ message: 'Place search error', error: error.message });
  }
});

// 2. REAL ROAD ROUTE + TURN-BY-TURN STEPS
router.get('/route', protect, async (req, res) => {
  try {
    const fromLat = Number(req.query.fromLat);
    const fromLng = Number(req.query.fromLng);
    const toLat = Number(req.query.toLat);
    const toLng = Number(req.query.toLng);

    if (
      [fromLat, fromLng, toLat, toLng].some((v) => Number.isNaN(v)) ||
      (toLat === 0 && toLng === 0)
    ) {
      return res.status(400).json({ message: 'Valid origin and destination coordinates are required' });
    }

    // Mappls Route Advance API when REST key is configured
    if (process.env.MAPPLS_REST_KEY) {
      try {
        const restKey = process.env.MAPPLS_REST_KEY;
        const mapplsUrl = `https://apis.mappls.com/advancedmaps/v1/${restKey}/route_adv/driving/${fromLng},${fromLat};${toLng},${toLat}?geometries=geojson&overview=full&steps=true`;
        const mRes = await fetch(mapplsUrl);
        if (mRes.ok) {
          const mData = await mRes.json();
          const route = mData.routes && mData.routes[0];
          if (route && route.geometry && Array.isArray(route.geometry.coordinates)) {
            const coords = route.geometry.coordinates.map(([lng, lat]) => ({
              latitude: lat,
              longitude: lng
            }));
            const steps = (route.legs?.[0]?.steps || []).map((s) => ({
              instruction: formatOsrmStep(s),
              distanceMeters: Math.round(s.distance || 0),
              latitude: s.maneuver?.location?.[1] || fromLat,
              longitude: s.maneuver?.location?.[0] || fromLng
            }));
            return res.json({
              provider: 'mappls',
              totalDistanceKm: Number(((route.distance || 0) / 1000).toFixed(1)),
              estimatedDurationMinutes: Math.round((route.duration || 0) / 60),
              coordinates: coords,
              steps
            });
          }
        }
      } catch (_) {
        // Fall through cleanly to OSRM fallback
      }
    }

    // Free OSRM real road routing fallback
    const osrmUrl = `https://router.project-osrm.org/route/v1/driving/${fromLng},${fromLat};${toLng},${toLat}?overview=full&geometries=geojson&steps=true`;
    const osrmRes = await fetch(osrmUrl);
    if (!osrmRes.ok) {
      return res.status(502).json({ message: 'Routing service unavailable' });
    }
    const osrmData = await osrmRes.json();
    const route = osrmData.routes && osrmData.routes[0];
    if (!route) {
      return res.status(404).json({ message: 'No road route found between points' });
    }

    const coordinates = (route.geometry?.coordinates || []).map(([lng, lat]) => ({
      latitude: lat,
      longitude: lng
    }));
    const steps = (route.legs?.[0]?.steps || []).map((s) => ({
      instruction: formatOsrmStep(s),
      distanceMeters: Math.round(s.distance || 0),
      latitude: s.maneuver?.location?.[1] || fromLat,
      longitude: s.maneuver?.location?.[0] || fromLng
    }));

    res.json({
      provider: 'osrm',
      totalDistanceKm: Number(((route.distance || 0) / 1000).toFixed(1)),
      estimatedDurationMinutes: Math.round((route.duration || 0) / 60),
      coordinates,
      steps
    });
  } catch (error) {
    res.status(500).json({ message: 'Routing error', error: error.message });
  }
});

module.exports = router;
