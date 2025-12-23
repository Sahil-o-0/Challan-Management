"""
Challan Management System - FastAPI Backend
Run: uvicorn main:app --host 0.0.0.0 --port 8000 --reload
"""

from fastapi import FastAPI, Depends, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from sqlalchemy import create_engine, Column, Integer, String, Boolean, DateTime, ForeignKey, Text, Date, Time, Numeric, DECIMAL
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker, Session, relationship
from pydantic import BaseModel, EmailStr
from typing import Optional, List
from datetime import datetime, date, time, timedelta
import jwt
from passlib.context import CryptContext
import os
import shutil
import subprocess
from decimal import Decimal

# Configuration
DATABASE_URL = "postgresql://postgres:1234@localhost:5433/postgres"
SECRET_KEY = "your-secret-key-change-this-in-production"
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 1440  # 24 hours

# Database setup
engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

# Password hashing
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

# Security
security = HTTPBearer()

# FastAPI app
app = FastAPI(title="Challan Management System API", version="1.0.0")

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ===================== Database Models =====================

class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True, index=True)
    username = Column(String, unique=True, index=True)
    password_hash = Column(String)
    full_name = Column(String)
    phone = Column(String)
    role = Column(String)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

class Staff(Base):
    __tablename__ = "staff"
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String)
    phone = Column(String)
    specialization = Column(String)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow)

class Client(Base):
    __tablename__ = "clients"
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String)
    phone = Column(String)
    address = Column(Text)
    email = Column(String, nullable=True)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow)

class Product(Base):
    __tablename__ = "products"
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String)
    category = Column(String)
    unit = Column(String)
    quantity = Column(DECIMAL(10, 2), default=0)
    min_stock_alert = Column(DECIMAL(10, 2), default=10)
    description = Column(Text)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow)

class Challan(Base):
    __tablename__ = "challans"
    id = Column(Integer, primary_key=True, index=True)
    challan_number = Column(String, unique=True)
    client_id = Column(Integer, ForeignKey("clients.id"))
    manager_id = Column(Integer, ForeignKey("users.id"))
    job_type = Column(String)
    status = Column(String, default="pending")
    issue_date = Column(Date)
    issue_time = Column(Time)
    completion_date = Column(Date, nullable=True)
    remarks = Column(Text)
    manager_signature = Column(Text)
    created_by = Column(Integer, ForeignKey("users.id"))
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow)

class ChallanStaff(Base):
    __tablename__ = "challan_staff"
    id = Column(Integer, primary_key=True, index=True)
    challan_id = Column(Integer, ForeignKey("challans.id"))
    staff_id = Column(Integer, ForeignKey("staff.id"))
    assigned_at = Column(DateTime, default=datetime.utcnow)

class ChallanItem(Base):
    __tablename__ = "challan_items"
    id = Column(Integer, primary_key=True, index=True)
    challan_id = Column(Integer, ForeignKey("challans.id"))
    product_id = Column(Integer, ForeignKey("products.id"))
    quantity_issued = Column(DECIMAL(10, 2))
    quantity_returned = Column(DECIMAL(10, 2), default=0)
    quantity_used = Column(DECIMAL(10, 2), default=0)
    remarks = Column(Text)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow)

class StockTransaction(Base):
    __tablename__ = "stock_transactions"
    id = Column(Integer, primary_key=True, index=True)
    product_id = Column(Integer, ForeignKey("products.id"))
    transaction_type = Column(String)
    quantity = Column(DECIMAL(10, 2))
    challan_id = Column(Integer, ForeignKey("challans.id"), nullable=True)
    performed_by = Column(Integer, ForeignKey("users.id"))
    remarks = Column(Text)
    created_at = Column(DateTime, default=datetime.utcnow)

class BackupLog(Base):
    __tablename__ = "backup_logs"
    id = Column(Integer, primary_key=True, index=True)
    backup_path = Column(String)
    backup_size = Column(Integer)
    performed_by = Column(Integer, ForeignKey("users.id"))
    status = Column(String)
    created_at = Column(DateTime, default=datetime.utcnow)

# ===================== Pydantic Schemas =====================

class UserLogin(BaseModel):
    username: str
    password: str
    admin_password: Optional[str] = None

class UserCreate(BaseModel):
    username: str
    password: str
    full_name: str
    phone: str
    role: str

class UserResponse(BaseModel):
    id: int
    username: str
    full_name: str
    phone: str
    role: str
    is_active: bool
    
    class Config:
        from_attributes = True

class StaffCreate(BaseModel):
    name: str
    phone: str
    specialization: Optional[str] = None

class StaffResponse(BaseModel):
    id: int
    name: str
    phone: str
    specialization: Optional[str]
    is_active: bool
    
    class Config:
        from_attributes = True

class ClientCreate(BaseModel):
    name: str
    phone: str
    address: str
    email: Optional[str] = None

class ClientResponse(BaseModel):
    id: int
    name: str
    phone: str
    address: str
    email: Optional[str]
    is_active: bool
    
    class Config:
        from_attributes = True

class ProductCreate(BaseModel):
    name: str
    category: str
    unit: str
    quantity: float
    min_stock_alert: float
    description: Optional[str] = None

class ProductUpdate(BaseModel):
    quantity: Optional[float] = None
    min_stock_alert: Optional[float] = None
    description: Optional[str] = None

class ProductResponse(BaseModel):
    id: int
    name: str
    category: str
    unit: str
    quantity: float
    min_stock_alert: float
    description: Optional[str]
    is_active: bool
    
    class Config:
        from_attributes = True

class ChallanItemCreate(BaseModel):
    product_id: int
    quantity_issued: float
    remarks: Optional[str] = None

class ChallanCreate(BaseModel):
    client_id: int
    manager_id: int
    staff_ids: List[int]
    job_type: str
    issue_date: date
    issue_time: time
    items: List[ChallanItemCreate]
    remarks: Optional[str] = None
    manager_signature: Optional[str] = None

class ChallanUpdate(BaseModel):
    status: Optional[str] = None
    completion_date: Optional[date] = None
    remarks: Optional[str] = None
    items: Optional[List[dict]] = None  # For updating returned quantities

class ChallanResponse(BaseModel):
    id: int
    challan_number: str
    client_id: int
    manager_id: int
    job_type: str
    status: str
    issue_date: date
    issue_time: time
    completion_date: Optional[date]
    remarks: Optional[str]
    created_at: datetime
    
    class Config:
        from_attributes = True

# ===================== Dependencies =====================

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

def verify_token(credentials: HTTPAuthorizationCredentials = Depends(security), db: Session = Depends(get_db)):
    try:
        token = credentials.credentials
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        username: str = payload.get("sub")
        if username is None:
            raise HTTPException(status_code=401, detail="Invalid token")
        
        user = db.query(User).filter(User.username == username).first()
        if user is None or not user.is_active:
            raise HTTPException(status_code=401, detail="User not found or inactive")
        
        return user
    except jwt.ExpiredSignatureError:
        raise HTTPException(status_code=401, detail="Token expired")
    except jwt.JWTError:
        raise HTTPException(status_code=401, detail="Invalid token")

def require_admin(current_user: User = Depends(verify_token)):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Admin access required")
    return current_user

# ===================== Utility Functions =====================

def create_access_token(data: dict):
    to_encode = data.copy()
    expire = datetime.utcnow() + timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)
    return encoded_jwt

def generate_challan_number(db: Session):
    today = datetime.now().strftime("%Y%m%d")
    last_challan = db.query(Challan).filter(
        Challan.challan_number.like(f"CH{today}%")
    ).order_by(Challan.challan_number.desc()).first()
    
    if last_challan:
        last_num = int(last_challan.challan_number[-4:])
        new_num = last_num + 1
    else:
        new_num = 1
    
    return f"CH{today}{new_num:04d}"

# ===================== API Routes =====================

@app.get("/")
def root():
    return {"message": "Challan Management System API", "version": "1.0.0"}

# Authentication
@app.post("/api/auth/login")
def login(credentials: UserLogin, db: Session = Depends(get_db)):

    print(f"[DEV-DEBUG] Login attempt -> username: {credentials.username}, password: {credentials.password!r}, admin_password: {credentials.admin_password!r}")
    user = db.query(User).filter(User.username == credentials.username).first()
    
    if not user or not pwd_context.verify(credentials.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Invalid credentials")
    
    if not user.is_active:
        raise HTTPException(status_code=403, detail="User account is inactive")
    
    # Check admin password if role is admin
    if user.role == "admin":
        ADMIN_PASSWORD = "admin@123"  # Change this in production
        if not credentials.admin_password or credentials.admin_password != ADMIN_PASSWORD:
            raise HTTPException(status_code=403, detail="Invalid admin password")
    
    access_token = create_access_token(data={"sub": user.username, "role": user.role})
    
    return {
        "access_token": access_token,
        "token_type": "bearer",
        "user": {
            "id": user.id,
            "username": user.username,
            "full_name": user.full_name,
            "role": user.role
        }
    }

@app.post("/api/auth/signup")
def signup(user_data: UserCreate, db: Session = Depends(get_db)):
    # Check if username exists
    if db.query(User).filter(User.username == user_data.username).first():
        raise HTTPException(status_code=400, detail="Username already exists")
    
    # Hash password
    hashed_password = pwd_context.hash(user_data.password)
    
    new_user = User(
        username=user_data.username,
        password_hash=hashed_password,
        full_name=user_data.full_name,
        phone=user_data.phone,
        role=user_data.role
    )
    
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    
    return {"message": "User created successfully", "user_id": new_user.id}

# Staff Management
@app.get("/api/staff", response_model=List[StaffResponse])
def get_staff(db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    staff_list = db.query(Staff).filter(Staff.is_active == True).all()
    return staff_list

@app.post("/api/staff", response_model=StaffResponse)
def create_staff(staff_data: StaffCreate, db: Session = Depends(get_db), current_user: User = Depends(require_admin)):
    new_staff = Staff(**staff_data.dict())
    db.add(new_staff)
    db.commit()
    db.refresh(new_staff)
    return new_staff

@app.put("/api/staff/{staff_id}")
def update_staff(staff_id: int, staff_data: StaffCreate, db: Session = Depends(get_db), current_user: User = Depends(require_admin)):
    staff = db.query(Staff).filter(Staff.id == staff_id).first()
    if not staff:
        raise HTTPException(status_code=404, detail="Staff not found")
    
    for key, value in staff_data.dict().items():
        setattr(staff, key, value)
    
    db.commit()
    return {"message": "Staff updated successfully"}

@app.delete("/api/staff/{staff_id}")
def delete_staff(staff_id: int, db: Session = Depends(get_db), current_user: User = Depends(require_admin)):
    staff = db.query(Staff).filter(Staff.id == staff_id).first()
    if not staff:
        raise HTTPException(status_code=404, detail="Staff not found")
    
    staff.is_active = False
    db.commit()
    return {"message": "Staff deleted successfully"}

# Client Management
@app.get("/api/clients", response_model=List[ClientResponse])
def get_clients(db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    clients = db.query(Client).filter(Client.is_active == True).all()
    return clients

@app.post("/api/clients", response_model=ClientResponse)
def create_client(client_data: ClientCreate, db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    new_client = Client(**client_data.dict())
    db.add(new_client)
    db.commit()
    db.refresh(new_client)
    return new_client

@app.put("/api/clients/{client_id}")
def update_client(client_id: int, client_data: ClientCreate, db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    client = db.query(Client).filter(Client.id == client_id).first()
    if not client:
        raise HTTPException(status_code=404, detail="Client not found")
    
    for key, value in client_data.dict().items():
        setattr(client, key, value)
    
    db.commit()
    return {"message": "Client updated successfully"}

@app.delete("/api/clients/{client_id}")
def delete_client(client_id: int, db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    client = db.query(Client).filter(Client.id == client_id).first()
    if not client:
        raise HTTPException(status_code=404, detail="Client not found")
    
    client.is_active = False
    db.commit()
    return {"message": "Client deleted successfully"}

# Product/Stock Management
@app.get("/api/products", response_model=List[ProductResponse])
def get_products(db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    products = db.query(Product).filter(Product.is_active == True).all()
    return products

@app.get("/api/products/low-stock")
def get_low_stock_products(db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    products = db.query(Product).filter(
        Product.is_active == True,
        Product.quantity <= Product.min_stock_alert
    ).all()
    return products

@app.post("/api/products", response_model=ProductResponse)
def create_product(product_data: ProductCreate, db: Session = Depends(get_db), current_user: User = Depends(require_admin)):
    new_product = Product(**product_data.dict())
    db.add(new_product)
    db.commit()
    db.refresh(new_product)
    
    # Log stock transaction
    transaction = StockTransaction(
        product_id=new_product.id,
        transaction_type="add",
        quantity=product_data.quantity,
        performed_by=current_user.id,
        remarks="Initial stock"
    )
    db.add(transaction)
    db.commit()
    
    return new_product

@app.put("/api/products/{product_id}/stock")
def update_product_stock(product_id: int, quantity: float, remarks: str, db: Session = Depends(get_db), current_user: User = Depends(require_admin)):
    product = db.query(Product).filter(Product.id == product_id).first()
    if not product:
        raise HTTPException(status_code=404, detail="Product not found")
    
    product.quantity = Decimal(str(quantity))
    
    # Log transaction
    transaction = StockTransaction(
        product_id=product_id,
        transaction_type="adjust",
        quantity=Decimal(str(quantity)),
        performed_by=current_user.id,
        remarks=remarks
    )
    db.add(transaction)
    db.commit()
    
    return {"message": "Stock updated successfully", "new_quantity": float(product.quantity)}

@app.delete("/api/products/{product_id}")
def delete_product(product_id: int, db: Session = Depends(get_db), current_user: User = Depends(require_admin)):
    product = db.query(Product).filter(Product.id == product_id).first()
    if not product:
        raise HTTPException(status_code=404, detail="Product not found")
    
    product.is_active = False
    db.commit()
    return {"message": "Product deleted successfully"}

# Challan Management
@app.post("/api/challans")
def create_challan(challan_data: ChallanCreate, db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    # Generate challan number
    challan_number = generate_challan_number(db)
    
    # Create challan
    new_challan = Challan(
        challan_number=challan_number,
        client_id=challan_data.client_id,
        manager_id=challan_data.manager_id,
        job_type=challan_data.job_type,
        issue_date=challan_data.issue_date,
        issue_time=challan_data.issue_time,
        remarks=challan_data.remarks,
        manager_signature=challan_data.manager_signature,
        created_by=current_user.id
    )
    db.add(new_challan)
    db.flush()
    
    # Add staff assignments
    for staff_id in challan_data.staff_ids:
        challan_staff = ChallanStaff(challan_id=new_challan.id, staff_id=staff_id)
        db.add(challan_staff)
    
    # Add items and update stock
    for item in challan_data.items:
        # Check stock availability
        product = db.query(Product).filter(Product.id == item.product_id).first()
        if not product:
            raise HTTPException(status_code=404, detail=f"Product {item.product_id} not found")
        
        if float(product.quantity) < item.quantity_issued:
            raise HTTPException(
                status_code=400, 
                detail=f"Insufficient stock for {product.name}. Available: {product.quantity}, Required: {item.quantity_issued}"
            )
        
        # Create challan item
        challan_item = ChallanItem(
            challan_id=new_challan.id,
            product_id=item.product_id,
            quantity_issued=Decimal(str(item.quantity_issued)),
            remarks=item.remarks
        )
        db.add(challan_item)
        
        # Update stock
        product.quantity -= Decimal(str(item.quantity_issued))
        
        # Log transaction
        transaction = StockTransaction(
            product_id=item.product_id,
            transaction_type="issue",
            quantity=Decimal(str(item.quantity_issued)),
            challan_id=new_challan.id,
            performed_by=current_user.id,
            remarks=f"Issued for challan {challan_number}"
        )
        db.add(transaction)
    
    db.commit()
    db.refresh(new_challan)
    
    return {"message": "Challan created successfully", "challan_number": challan_number, "challan_id": new_challan.id}

@app.get("/api/challans")
def get_challans(
    skip: int = 0, 
    limit: int = 50,
    status: Optional[str] = None,
    db: Session = Depends(get_db), 
    current_user: User = Depends(verify_token)
):
    query = db.query(Challan).order_by(Challan.created_at.desc())
    
    if status:
        query = query.filter(Challan.status == status)
    
    challans = query.offset(skip).limit(limit).all()
    
    result = []
    for challan in challans:
        client = db.query(Client).filter(Client.id == challan.client_id).first()
        manager = db.query(User).filter(User.id == challan.manager_id).first()
        staff_assignments = db.query(ChallanStaff).filter(ChallanStaff.challan_id == challan.id).all()
        staff = [db.query(Staff).filter(Staff.id == cs.staff_id).first() for cs in staff_assignments]
        items = db.query(ChallanItem).filter(ChallanItem.challan_id == challan.id).all()
        
        result.append({
            "id": challan.id,
            "challan_number": challan.challan_number,
            "client": {"id": client.id, "name": client.name, "phone": client.phone, "address": client.address} if client else None,
            "manager": {"id": manager.id, "name": manager.full_name, "phone": manager.phone} if manager else None,
            "staff": [{"id": s.id, "name": s.name, "phone": s.phone} for s in staff if s],
            "job_type": challan.job_type,
            "status": challan.status,
            "issue_date": challan.issue_date.isoformat(),
            "issue_time": challan.issue_time.isoformat(),
            "completion_date": challan.completion_date.isoformat() if challan.completion_date else None,
            "remarks": challan.remarks,
            "items": [
                {
                    "product": db.query(Product).filter(Product.id == item.product_id).first().name,
                    "quantity_issued": float(item.quantity_issued),
                    "quantity_returned": float(item.quantity_returned),
                    "quantity_used": float(item.quantity_used),
                    "unit": db.query(Product).filter(Product.id == item.product_id).first().unit
                }
                for item in items
            ],
            "created_at": challan.created_at.isoformat()
        })
    
    return result

@app.get("/api/challans/{challan_id}")
def get_challan_detail(challan_id: int, db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    challan = db.query(Challan).filter(Challan.id == challan_id).first()
    if not challan:
        raise HTTPException(status_code=404, detail="Challan not found")
    
    client = db.query(Client).filter(Client.id == challan.client_id).first()
    manager = db.query(User).filter(User.id == challan.manager_id).first()
    staff_assignments = db.query(ChallanStaff).filter(ChallanStaff.challan_id == challan.id).all()
    staff = [db.query(Staff).filter(Staff.id == cs.staff_id).first() for cs in staff_assignments]
    items = db.query(ChallanItem).filter(ChallanItem.challan_id == challan.id).all()
    
    items_detail = []
    for item in items:
        product = db.query(Product).filter(Product.id == item.product_id).first()
        items_detail.append({
            "id": item.id,
            "product_id": product.id,
            "product_name": product.name,
            "quantity_issued": float(item.quantity_issued),
            "quantity_returned": float(item.quantity_returned),
            "quantity_used": float(item.quantity_used),
            "unit": product.unit,
            "remarks": item.remarks
        })
    
    return {
        "id": challan.id,
        "challan_number": challan.challan_number,
        "client": {"id": client.id, "name": client.name, "phone": client.phone, "address": client.address},
        "manager": {"id": manager.id, "name": manager.full_name, "phone": manager.phone},
        "staff": [{"id": s.id, "name": s.name, "phone": s.phone} for s in staff if s],
        "job_type": challan.job_type,
        "status": challan.status,
        "issue_date": challan.issue_date.isoformat(),
        "issue_time": challan.issue_time.isoformat(),
        "completion_date": challan.completion_date.isoformat() if challan.completion_date else None,
        "remarks": challan.remarks,
        "manager_signature": challan.manager_signature,
        "items": items_detail,
        "created_at": challan.created_at.isoformat()
    }

@app.put("/api/challans/{challan_id}")
def update_challan(challan_id: int, update_data: ChallanUpdate, db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    challan = db.query(Challan).filter(Challan.id == challan_id).first()
    if not challan:
        raise HTTPException(status_code=404, detail="Challan not found")
    
    # Update basic fields
    if update_data.status:
        challan.status = update_data.status
    if update_data.completion_date:
        challan.completion_date = update_data.completion_date
    if update_data.remarks is not None:
        challan.remarks = update_data.remarks
    
    # Update items (for returns)
    if update_data.items:
        for item_update in update_data.items:
            item_id = item_update.get("id")
            quantity_returned = item_update.get("quantity_returned")
            
            if item_id and quantity_returned is not None:
                challan_item = db.query(ChallanItem).filter(ChallanItem.id == item_id).first()
                if challan_item:
                    # Calculate the difference in returned quantity
                    diff = Decimal(str(quantity_returned)) - challan_item.quantity_returned
                    challan_item.quantity_returned = Decimal(str(quantity_returned))
                    challan_item.quantity_used = challan_item.quantity_issued - challan_item.quantity_returned
                    
                    # Update stock
                    if diff != 0:
                        product = db.query(Product).filter(Product.id == challan_item.product_id).first()
                        product.quantity += diff
                        
                        # Log transaction
                        transaction = StockTransaction(
                            product_id=challan_item.product_id,
                            transaction_type="return",
                            quantity=diff,
                            challan_id=challan_id,
                            performed_by=current_user.id,
                            remarks=f"Returned from challan {challan.challan_number}"
                        )
                        db.add(transaction)
    
    db.commit()
    return {"message": "Challan updated successfully"}

# Backup
@app.post("/api/backup")
def create_backup(db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    try:
        backup_dir = "backups"
        os.makedirs(backup_dir, exist_ok=True)
        
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        backup_file = os.path.join(backup_dir, f"challan_backup_{timestamp}.sql")
        
        # PostgreSQL backup command
        backup_command = f"pg_dump -U postgres -h localhost -d challan_db -f {backup_file}"
        
        result = subprocess.run(backup_command, shell=True, capture_output=True)
        
        if result.returncode == 0:
            backup_size = os.path.getsize(backup_file)
            
            # Log backup
            backup_log = BackupLog(
                backup_path=backup_file,
                backup_size=backup_size,
                performed_by=current_user.id,
                status="success"
            )
            db.add(backup_log)
            db.commit()
            
            return {
                "message": "Backup created successfully",
                "backup_file": backup_file,
                "size": backup_size,
                "timestamp": timestamp
            }
        else:
            raise HTTPException(status_code=500, detail="Backup failed")
            
    except Exception as e:
        backup_log = BackupLog(
            backup_path="",
            backup_size=0,
            performed_by=current_user.id,
            status="failed"
        )
        db.add(backup_log)
        db.commit()
        
        raise HTTPException(status_code=500, detail=f"Backup error: {str(e)}")

@app.get("/api/backup/history")
def get_backup_history(db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    backups = db.query(BackupLog).order_by(BackupLog.created_at.desc()).limit(20).all()
    
    return [
        {
            "id": backup.id,
            "backup_path": backup.backup_path,
            "backup_size": backup.backup_size,
            "status": backup.status,
            "created_at": backup.created_at.isoformat(),
            "performed_by": db.query(User).filter(User.id == backup.performed_by).first().full_name if backup.performed_by else None
        }
        for backup in backups
    ]

# Dashboard Statistics
@app.get("/api/dashboard/stats")
def get_dashboard_stats(db: Session = Depends(get_db), current_user: User = Depends(verify_token)):
    total_challans = db.query(Challan).count()
    pending_challans = db.query(Challan).filter(Challan.status == "pending").count()
    completed_challans = db.query(Challan).filter(Challan.status == "completed").count()
    low_stock_products = db.query(Product).filter(
        Product.is_active == True,
        Product.quantity <= Product.min_stock_alert
    ).count()
    
    # Recent challans
    recent_challans = db.query(Challan).order_by(Challan.created_at.desc()).limit(5).all()
    
    return {
        "total_challans": total_challans,
        "pending_challans": pending_challans,
        "completed_challans": completed_challans,
        "low_stock_products": low_stock_products,
        "recent_challans": [
            {
                "challan_number": c.challan_number,
                "status": c.status,
                "issue_date": c.issue_date.isoformat()
            }
            for c in recent_challans
        ]
    }

# Search
@app.get("/api/search/challans")
def search_challans(
    query: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(verify_token)
):
    challans = db.query(Challan).filter(
        Challan.challan_number.ilike(f"%{query}%")
    ).limit(10).all()
    
    return [
        {
            "id": c.id,
            "challan_number": c.challan_number,
            "status": c.status,
            "issue_date": c.issue_date.isoformat()
        }
        for c in challans
    ]

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)