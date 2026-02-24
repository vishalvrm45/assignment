const { v4: uuidv4 } = require('uuid');
const { seedRides } = require('./store/rideStore');

const MOCK_RIDES = [
  {
    id: uuidv4(),
    status: 'REQUESTED',
    driverId: null,
    pickup: {
      lat: 37.7749,
      lng: -122.4194,
      address: '123 Market St, San Francisco, CA',
    },
    dropoff: {
      lat: 37.7849,
      lng: -122.4094,
      address: '456 Mission St, San Francisco, CA',
    },
    locations: [],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  },
  {
    id: uuidv4(),
    status: 'REQUESTED',
    driverId: null,
    pickup: {
      lat: 37.7831,
      lng: -122.4039,
      address: '789 Howard St, San Francisco, CA',
    },
    dropoff: {
      lat: 37.7751,
      lng: -122.3959,
      address: '321 Folsom St, San Francisco, CA',
    },
    locations: [],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  },
  {
    id: uuidv4(),
    status: 'REQUESTED',
    driverId: null,
    pickup: {
      lat: 37.7934,
      lng: -122.3964,
      address: '555 Brannan St, San Francisco, CA',
    },
    dropoff: {
      lat: 37.8044,
      lng: -122.2712,
      address: '100 Grand Ave, Oakland, CA',
    },
    locations: [],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  },
  {
    id: uuidv4(),
    status: 'REQUESTED',
    driverId: null,
    pickup: {
      lat: 37.7847,
      lng: -122.4094,
      address: '200 Spear St, San Francisco, CA',
    },
    dropoff: {
      lat: 37.7699,
      lng: -122.4662,
      address: '1 Sausalito Ferry Terminal, Sausalito, CA',
    },
    locations: [],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  },
  {
    id: uuidv4(),
    status: 'REQUESTED',
    driverId: null,
    pickup: {
      lat: 37.3317,
      lng: -121.8912,
      address: '1 Apple Park Way, Cupertino, CA',
    },
    dropoff: {
      lat: 37.3861,
      lng: -122.0839,
      address: '1600 Amphitheatre Pkwy, Mountain View, CA',
    },
    locations: [],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  },
  {
    id: uuidv4(),
    status: 'REQUESTED',
    driverId: null,
    pickup: {
      lat: 37.3541,
      lng: -121.9552,
      address: '535 W Capitol Expy, San Jose, CA',
    },
    dropoff: {
      lat: 37.3382,
      lng: -121.8863,
      address: '19111 Stevens Creek Blvd, Cupertino, CA',
    },
    locations: [],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  },
  {
    id: uuidv4(),
    status: 'REQUESTED',
    driverId: null,
    pickup: {
      lat: 37.8024,
      lng: -122.4058,
      address: '1 Ferry Building, San Francisco, CA',
    },
    dropoff: {
      lat: 37.8199,
      lng: -122.4783,
      address: 'Golden Gate Bridge Vista Point, Sausalito, CA',
    },
    locations: [],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  },
  {
    id: uuidv4(),
    status: 'REQUESTED',
    driverId: null,
    pickup: {
      lat: 37.4220,
      lng: -122.0841,
      address: '1 Google Way, Mountain View, CA',
    },
    dropoff: {
      lat: 37.3861,
      lng: -122.0839,
      address: '1600 Amphitheatre Pkwy, Mountain View, CA',
    },
    locations: [],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  },
  {
    id: uuidv4(),
    status: 'REQUESTED',
    driverId: null,
    pickup: {
      lat: 37.7849,
      lng: -122.4094,
      address: '50 Fremont St, San Francisco, CA',
    },
    dropoff: {
      lat: 37.6213,
      lng: -122.3790,
      address: 'SFO International Airport, San Francisco, CA',
    },
    locations: [],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  },
];

function seed() {
  seedRides(MOCK_RIDES);
  console.log(`[Seed] Loaded ${MOCK_RIDES.length} mock rides.`);
}

module.exports = { seed };
