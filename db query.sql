-- Challan Management System - PostgreSQL Database Schema

-- Users table (for authentication)
CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(15),
    role VARCHAR(20) NOT NULL CHECK (role IN ('admin', 'manager')),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Staff table (field workers)
CREATE TABLE staff (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) NOT NULL,
    specialization VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Clients table
CREATE TABLE clients (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) NOT NULL,
    address TEXT NOT NULL,
    email VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Products/Stock table
CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    unit VARCHAR(20) NOT NULL, -- 'meters', 'pieces', 'boxes', etc.
    quantity DECIMAL(10, 2) NOT NULL DEFAULT 0,
    min_stock_alert DECIMAL(10, 2) DEFAULT 10,
    description TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Challans table
CREATE TABLE challans (
    id SERIAL PRIMARY KEY,
    challan_number VARCHAR(50) UNIQUE NOT NULL,
    client_id INTEGER REFERENCES clients(id),
    manager_id INTEGER REFERENCES users(id),
    job_type VARCHAR(50) NOT NULL, -- 'installation', 'service', 'repair'
    status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'returned', 'cancelled')),
    issue_date DATE NOT NULL,
    issue_time TIME NOT NULL,
    completion_date DATE,
    remarks TEXT,
    manager_signature TEXT, -- Base64 encoded signature
    created_by INTEGER REFERENCES users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Challan staff assignment
CREATE TABLE challan_staff (
    id SERIAL PRIMARY KEY,
    challan_id INTEGER REFERENCES challans(id) ON DELETE CASCADE,
    staff_id INTEGER REFERENCES staff(id),
    assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Challan items (products issued)
CREATE TABLE challan_items (
    id SERIAL PRIMARY KEY,
    challan_id INTEGER REFERENCES challans(id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(id),
    quantity_issued DECIMAL(10, 2) NOT NULL,
    quantity_returned DECIMAL(10, 2) DEFAULT 0,
    quantity_used DECIMAL(10, 2) DEFAULT 0,
    remarks TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Stock transaction log
CREATE TABLE stock_transactions (
    id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(id),
    transaction_type VARCHAR(20) NOT NULL CHECK (transaction_type IN ('add', 'issue', 'return', 'adjust')),
    quantity DECIMAL(10, 2) NOT NULL,
    challan_id INTEGER REFERENCES challans(id),
    performed_by INTEGER REFERENCES users(id),
    remarks TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Backup logs
CREATE TABLE backup_logs (
    id SERIAL PRIMARY KEY,
    backup_path VARCHAR(255) NOT NULL,
    backup_size BIGINT,
    performed_by INTEGER REFERENCES users(id),
    status VARCHAR(20) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for better performance
CREATE INDEX idx_challans_client ON challans(client_id);
CREATE INDEX idx_challans_manager ON challans(manager_id);
CREATE INDEX idx_challans_date ON challans(issue_date DESC);
CREATE INDEX idx_challan_items_challan ON challan_items(challan_id);
CREATE INDEX idx_challan_items_product ON challan_items(product_id);
CREATE INDEX idx_stock_transactions_product ON stock_transactions(product_id);
CREATE INDEX idx_users_username ON users(username);

-- Create trigger for updating updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_staff_updated_at BEFORE UPDATE ON staff
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_clients_updated_at BEFORE UPDATE ON clients
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_products_updated_at BEFORE UPDATE ON products
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_challans_updated_at BEFORE UPDATE ON challans
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert default admin user (password: admin123)
INSERT INTO users (username, password_hash, full_name, phone, role) 
VALUES ('admin', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5FS0wN0h0LQHG', 'System Admin', '9999999999', 'admin');

-- Insert sample products
INSERT INTO products (name, category, unit, quantity, min_stock_alert, description) VALUES
('CCTV Camera - Dome', 'CCTV', 'pieces', 50, 10, '2MP Dome Camera'),
('CCTV Camera - Bullet', 'CCTV', 'pieces', 40, 10, '2MP Bullet Camera'),
('CAT6 Cable', 'Cable', 'meters', 500, 50, 'CAT6 Ethernet Cable'),
('RJ45 Connector', 'Connector', 'pieces', 200, 20, 'RJ45 Network Connector'),
('DVR 8 Channel', 'CCTV', 'pieces', 15, 5, '8 Channel Digital Video Recorder'),
('Power Supply 12V', 'Power', 'pieces', 30, 10, '12V 2A Power Supply'),
('Biometric Device', 'Biometric', 'pieces', 10, 5, 'Fingerprint Attendance System'),
('Fire Alarm Panel', 'Fire Safety', 'pieces', 8, 3, 'Fire Alarm Control Panel'),
('Smoke Detector', 'Fire Safety', 'pieces', 25, 10, 'Optical Smoke Detector'),
('BNC Connector', 'Connector', 'pieces', 150, 30, 'BNC Video Connector');