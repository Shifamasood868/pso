/*
  # Petrol Pump Specific Tables
  
  1. New Tables
    - `fuel_tanks` - Fuel tank management
      - `id` (uuid, primary key)
      - `store_id` (uuid, references stores)
      - `fuel_type` (text) - diesel, petrol, premium
      - `capacity` (decimal) - in liters
      - `current_level` (decimal) - in liters
      - `price_per_liter` (decimal)
      - `created_at` (timestamptz)
      - `updated_at` (timestamptz)
    
    - `fuel_sales` - Fuel sales transactions
      - `id` (uuid, primary key)
      - `store_id` (uuid, references stores)
      - `tank_id` (uuid, references fuel_tanks)
      - `sale_id` (uuid, references sales, nullable)
      - `pump_number` (text)
      - `liters` (decimal)
      - `price_per_liter` (decimal)
      - `total_amount` (decimal)
      - `operator_id` (uuid, references profiles)
      - `created_at` (timestamptz)
    
    - `fuel_deliveries` - Fuel delivery tracking
      - `id` (uuid, primary key)
      - `store_id` (uuid, references stores)
      - `tank_id` (uuid, references fuel_tanks)
      - `supplier_id` (uuid, references suppliers)
      - `liters_delivered` (decimal)
      - `cost_per_liter` (decimal)
      - `total_cost` (decimal)
      - `delivery_date` (date)
      - `created_at` (timestamptz)
  
  2. Security
    - Enable RLS on all tables
    - Add policies for authenticated users
*/

-- Fuel tanks table
CREATE TABLE IF NOT EXISTS fuel_tanks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores ON DELETE CASCADE,
  fuel_type text NOT NULL CHECK (fuel_type IN ('diesel', 'petrol', 'premium', 'super')),
  capacity decimal(10,2) NOT NULL,
  current_level decimal(10,2) NOT NULL DEFAULT 0,
  price_per_liter decimal(10,2) NOT NULL,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE fuel_tanks ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view fuel tanks"
  ON fuel_tanks FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Managers and admins can manage fuel tanks"
  ON fuel_tanks FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager')
    )
  );

-- Fuel sales table
CREATE TABLE IF NOT EXISTS fuel_sales (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores ON DELETE CASCADE,
  tank_id uuid NOT NULL REFERENCES fuel_tanks ON DELETE RESTRICT,
  sale_id uuid REFERENCES sales ON DELETE SET NULL,
  pump_number text NOT NULL,
  liters decimal(10,2) NOT NULL,
  price_per_liter decimal(10,2) NOT NULL,
  total_amount decimal(10,2) NOT NULL,
  operator_id uuid NOT NULL REFERENCES profiles ON DELETE RESTRICT,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE fuel_sales ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view fuel sales"
  ON fuel_sales FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Cashiers can create fuel sales"
  ON fuel_sales FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager', 'cashier')
    )
  );

-- Fuel deliveries table
CREATE TABLE IF NOT EXISTS fuel_deliveries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores ON DELETE CASCADE,
  tank_id uuid NOT NULL REFERENCES fuel_tanks ON DELETE RESTRICT,
  supplier_id uuid REFERENCES suppliers ON DELETE SET NULL,
  liters_delivered decimal(10,2) NOT NULL,
  cost_per_liter decimal(10,2) NOT NULL,
  total_cost decimal(10,2) NOT NULL,
  delivery_date date NOT NULL DEFAULT CURRENT_DATE,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE fuel_deliveries ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view fuel deliveries"
  ON fuel_deliveries FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Managers and admins can manage fuel deliveries"
  ON fuel_deliveries FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager', 'accountant')
    )
  );