-- PawCare AI — Marketplace Database Tables
-- Run this AFTER the existing users/pets/bookings tables are created

CREATE TABLE IF NOT EXISTS marketplace_items (
    item_id SERIAL PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL,
    image_url TEXT,
    category VARCHAR(50),
    stock INTEGER DEFAULT 0,
    created_by INTEGER REFERENCES users(user_id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS cart_items (
    cart_item_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id),
    item_id INTEGER REFERENCES marketplace_items(item_id),
    quantity INTEGER DEFAULT 1
);

CREATE TABLE IF NOT EXISTS orders (
    order_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id),
    total_amount DECIMAL(10,2),
    status VARCHAR(20) DEFAULT 'Placed',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INTEGER REFERENCES orders(order_id),
    item_id INTEGER REFERENCES marketplace_items(item_id),
    quantity INTEGER,
    price DECIMAL(10,2)
);

CREATE TABLE IF NOT EXISTS care_services (
    service_id  SERIAL PRIMARY KEY,
    pet_id      INTEGER REFERENCES pets(pet_id),
    user_id     INTEGER REFERENCES users(user_id),
    category    VARCHAR(20) NOT NULL,          -- 'Vaccination', 'Grooming', 'Training'
    service_type VARCHAR(100) NOT NULL,        -- e.g. 'Rabies Vaccine', 'Full Grooming'
    scheduled_date DATE NOT NULL,
    notes       TEXT,
    status      VARCHAR(20) DEFAULT 'Scheduled',
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS daycare_centers (
    center_id       SERIAL PRIMARY KEY,
    name            VARCHAR(200) NOT NULL,
    location        VARCHAR(300),
    description     TEXT,
    rating          DECIMAL(2,1) DEFAULT 4.0,
    price_per_day   DECIMAL(10,2),
    image_url       TEXT,
    phone           VARCHAR(20),
    -- Suitability flags
    accepts_small   BOOLEAN DEFAULT true,
    accepts_medium  BOOLEAN DEFAULT true,
    accepts_large   BOOLEAN DEFAULT true,
    -- Specializations
    has_climate_control  BOOLEAN DEFAULT false,
    has_outdoor_space    BOOLEAN DEFAULT false,
    has_training         BOOLEAN DEFAULT false,
    has_grooming         BOOLEAN DEFAULT false,
    has_vet_onsite       BOOLEAN DEFAULT false,
    has_webcam           BOOLEAN DEFAULT false,
    -- Behavior handling
    handles_anxious      BOOLEAN DEFAULT false,
    handles_aggressive   BOOLEAN DEFAULT false,
    handles_energetic    BOOLEAN DEFAULT true,
    -- Age suitability
    accepts_puppies      BOOLEAN DEFAULT true,
    accepts_senior       BOOLEAN DEFAULT true,
    -- Specialization tags (comma-separated)
    specializations      TEXT,
    created_at           TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Seed daycare centers (only if table is empty)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM daycare_centers LIMIT 1) THEN
    INSERT INTO daycare_centers (name, location, description, rating, price_per_day, accepts_small, accepts_medium, accepts_large, has_climate_control, has_outdoor_space, has_training, has_grooming, has_vet_onsite, has_webcam, handles_anxious, handles_aggressive, handles_energetic, accepts_puppies, accepts_senior, specializations) VALUES
    ('PawParadise Premium Daycare', '123 Oak Street, Downtown', 'A luxury daycare with spacious indoor/outdoor areas, climate control, and certified trainers. Perfect for all breeds and sizes.', 4.8, 55.00, true, true, true, true, true, true, true, true, true, true, false, true, true, true, 'luxury,all-breeds,climate-controlled,outdoor-play,training,grooming'),
    ('Tiny Paws Boutique Care', '45 Maple Avenue, Midtown', 'Specialized small-breed daycare with cozy indoor spaces, gentle handling, and a quiet atmosphere for sensitive pets.', 4.7, 40.00, true, true, false, true, false, false, true, false, true, true, false, false, true, true, 'small-breeds,gentle-care,quiet,anxious-friendly,senior-friendly'),
    ('Active Tails Adventure Center', '789 Pine Road, Eastside', 'High-energy daycare with agility courses, hiking trails, and open fields. Ideal for active and energetic dogs.', 4.6, 45.00, false, true, true, false, true, true, false, false, false, false, false, true, true, false, 'energetic,agility,outdoor-adventure,training,large-breeds'),
    ('Safe Haven Pet Retreat', '256 Elm Drive, Westside', 'Behavior-specialized daycare with certified animal behaviorists. One-on-one supervised care for pets with anxiety or reactivity.', 4.9, 65.00, true, true, true, true, false, true, false, true, true, true, true, true, true, true, 'behavior-specialist,anxiety,aggressive,one-on-one,vet-onsite'),
    ('Sunny Meadows Daycare', '678 Birch Lane, Suburbs', 'A family-run daycare with large grassy play areas, webcam monitoring, and a friendly community vibe. Great value for money.', 4.4, 30.00, true, true, true, false, true, false, false, false, true, false, false, true, true, false, 'budget-friendly,outdoor,webcam,community,family-run'),
    ('Golden Years Senior Pet Care', '90 Willow Court, Northside', 'Dedicated senior pet daycare with gentle activities, orthopedic beds, vet check-ins, and medication management.', 4.8, 50.00, true, true, true, true, false, false, true, true, true, true, false, false, false, true, 'senior-care,gentle,vet-onsite,medical,climate-controlled');
  END IF;
END $$;

