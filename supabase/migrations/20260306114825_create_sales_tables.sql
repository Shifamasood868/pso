/*
  # Sales and Transaction Tables
  
  1. New Tables
    - `sales` - Main sales/invoice table
      - `id` (uuid, primary key)
      - `store_id` (uuid, references stores)
      - `customer_id` (uuid, references customers, nullable)
      - `cashier_id` (uuid, references profiles)
      - `invoice_number` (text, unique)
      - `subtotal` (decimal)
      - `tax_amount` (decimal)
      - `discount_amount` (decimal)
      - `total_amount` (decimal)
      - `payment_method` (text) - cash, card, online
      - `payment_status` (text) - paid, pending, partial
      - `created_at` (timestamptz)
    
    - `sale_items` - Individual items in each sale
      - `id` (uuid, primary key)
      - `sale_id` (uuid, references sales)
      - `product_id` (uuid, references products)
      - `quantity` (integer)
      - `unit_price` (decimal)
      - `discount` (decimal)
      - `total` (decimal)
    
    - `purchases` - Purchase orders from suppliers
      - `id` (uuid, primary key)
      - `store_id` (uuid, references stores)
      - `supplier_id` (uuid, references suppliers)
      - `purchase_number` (text, unique)
      - `total_amount` (decimal)
      - `payment_status` (text)
      - `created_by` (uuid, references profiles)
      - `created_at` (timestamptz)
    
    - `purchase_items` - Individual items in each purchase
      - `id` (uuid, primary key)
      - `purchase_id` (uuid, references purchases)
      - `product_id` (uuid, references products)
      - `quantity` (integer)
      - `unit_cost` (decimal)
      - `total` (decimal)
    
    - `expenses` - Business expenses
      - `id` (uuid, primary key)
      - `store_id` (uuid, references stores)
      - `title` (text)
      - `amount` (decimal)
      - `category` (text)
      - `description` (text)
      - `created_by` (uuid, references profiles)
      - `expense_date` (date)
      - `created_at` (timestamptz)
  
  2. Security
    - Enable RLS on all tables
    - Add appropriate policies for each role
*/

-- Sales table
CREATE TABLE IF NOT EXISTS sales (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores ON DELETE CASCADE,
  customer_id uuid REFERENCES customers ON DELETE SET NULL,
  cashier_id uuid NOT NULL REFERENCES profiles ON DELETE RESTRICT,
  invoice_number text UNIQUE NOT NULL,
  subtotal decimal(10,2) NOT NULL DEFAULT 0,
  tax_amount decimal(10,2) NOT NULL DEFAULT 0,
  discount_amount decimal(10,2) NOT NULL DEFAULT 0,
  total_amount decimal(10,2) NOT NULL,
  payment_method text NOT NULL DEFAULT 'cash' CHECK (payment_method IN ('cash', 'card', 'online')),
  payment_status text NOT NULL DEFAULT 'paid' CHECK (payment_status IN ('paid', 'pending', 'partial')),
  created_at timestamptz DEFAULT now()
);

ALTER TABLE sales ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view sales"
  ON sales FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Cashiers can create sales"
  ON sales FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager', 'cashier')
    )
  );

CREATE POLICY "Managers and admins can manage sales"
  ON sales FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager', 'accountant')
    )
  );

-- Sale items table
CREATE TABLE IF NOT EXISTS sale_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  sale_id uuid NOT NULL REFERENCES sales ON DELETE CASCADE,
  product_id uuid NOT NULL REFERENCES products ON DELETE RESTRICT,
  quantity integer NOT NULL,
  unit_price decimal(10,2) NOT NULL,
  discount decimal(10,2) DEFAULT 0,
  total decimal(10,2) NOT NULL
);

ALTER TABLE sale_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view sale items"
  ON sale_items FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Cashiers can create sale items"
  ON sale_items FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager', 'cashier')
    )
  );

-- Purchases table
CREATE TABLE IF NOT EXISTS purchases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores ON DELETE CASCADE,
  supplier_id uuid NOT NULL REFERENCES suppliers ON DELETE RESTRICT,
  purchase_number text UNIQUE NOT NULL,
  total_amount decimal(10,2) NOT NULL,
  payment_status text NOT NULL DEFAULT 'pending' CHECK (payment_status IN ('paid', 'pending', 'partial')),
  created_by uuid NOT NULL REFERENCES profiles ON DELETE RESTRICT,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE purchases ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view purchases"
  ON purchases FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Managers and admins can manage purchases"
  ON purchases FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager', 'accountant')
    )
  );

-- Purchase items table
CREATE TABLE IF NOT EXISTS purchase_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  purchase_id uuid NOT NULL REFERENCES purchases ON DELETE CASCADE,
  product_id uuid NOT NULL REFERENCES products ON DELETE RESTRICT,
  quantity integer NOT NULL,
  unit_cost decimal(10,2) NOT NULL,
  total decimal(10,2) NOT NULL
);

ALTER TABLE purchase_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view purchase items"
  ON purchase_items FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Managers and admins can manage purchase items"
  ON purchase_items FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager', 'accountant')
    )
  );

-- Expenses table
CREATE TABLE IF NOT EXISTS expenses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES stores ON DELETE CASCADE,
  title text NOT NULL,
  amount decimal(10,2) NOT NULL,
  category text NOT NULL,
  description text,
  created_by uuid NOT NULL REFERENCES profiles ON DELETE RESTRICT,
  expense_date date NOT NULL DEFAULT CURRENT_DATE,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE expenses ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view expenses"
  ON expenses FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Managers and admins can manage expenses"
  ON expenses FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'manager', 'accountant')
    )
  );