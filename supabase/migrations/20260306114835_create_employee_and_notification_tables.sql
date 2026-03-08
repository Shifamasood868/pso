/*
  # Employee Shift and Notification Tables
  
  1. New Tables
    - `shifts` - Employee shift tracking
      - `id` (uuid, primary key)
      - `store_id` (uuid, references stores)
      - `employee_id` (uuid, references profiles)
      - `shift_start` (timestamptz)
      - `shift_end` (timestamptz)
      - `total_sales` (decimal)
      - `transactions_count` (integer)
      - `created_at` (timestamptz)
    
    - `notifications` - System notifications
      - `id` (uuid, primary key)
      - `store_id` (uuid, references stores)
      - `user_id` (uuid, references profiles, nullable)
      - `title` (text)
      - `message` (text)
      - `type` (text) - low_stock, low_fuel, sale_summary, credit_warning
      - `is_read` (boolean)
      - `created_at` (timestamptz)
    
    - `settings` - Store configuration
      - `id` (uuid, primary key)
      - `store_id` (uuid, references stores, unique)
      - `invoice_prefix` (text)
      - `invoice_footer` (text)
      - `low_stock_threshold` (integer)
      - `enable_notifications` (boolean)
      - `printer_settings` (jsonb)
      - `created_at` (timestamptz)
      - `updated_at` (timestamptz)
  
  2. Security
    - Enable RLS on all tables
    - Add policies for authenticated users
*/

-- Shifts table
CREATE TABLE IF NOT EXISTS shifts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores ON DELETE CASCADE,
  employee_id uuid NOT NULL REFERENCES profiles ON DELETE CASCADE,
  shift_start timestamptz NOT NULL,
  shift_end timestamptz,
  total_sales decimal(10,2) DEFAULT 0,
  transactions_count integer DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE shifts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own shifts"
  ON shifts FOR SELECT
  TO authenticated
  USING (
    employee_id = auth.uid() OR
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager')
    )
  );

CREATE POLICY "Managers and admins can manage shifts"
  ON shifts FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager')
    )
  );

-- Notifications table
CREATE TABLE IF NOT EXISTS notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores ON DELETE CASCADE,
  user_id uuid REFERENCES profiles ON DELETE CASCADE,
  title text NOT NULL,
  message text NOT NULL,
  type text NOT NULL CHECK (type IN ('low_stock', 'low_fuel', 'sale_summary', 'credit_warning', 'system')),
  is_read boolean DEFAULT false,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own notifications"
  ON notifications FOR SELECT
  TO authenticated
  USING (
    user_id = auth.uid() OR user_id IS NULL OR
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager')
    )
  );

CREATE POLICY "System can create notifications"
  ON notifications FOR INSERT
  TO authenticated
  WITH CHECK (true);

CREATE POLICY "Users can update own notifications"
  ON notifications FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- Settings table
CREATE TABLE IF NOT EXISTS settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid UNIQUE NOT NULL REFERENCES stores ON DELETE CASCADE,
  invoice_prefix text DEFAULT 'INV',
  invoice_footer text,
  low_stock_threshold integer DEFAULT 10,
  enable_notifications boolean DEFAULT true,
  printer_settings jsonb DEFAULT '{}',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view settings"
  ON settings FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Admins can manage settings"
  ON settings FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_sales_created_at ON sales(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_sales_store_id ON sales(store_id);
CREATE INDEX IF NOT EXISTS idx_products_store_id ON products(store_id);
CREATE INDEX IF NOT EXISTS idx_products_barcode ON products(barcode);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_shifts_employee_id ON shifts(employee_id);