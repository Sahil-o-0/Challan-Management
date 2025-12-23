from passlib.context import CryptContext

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

stored_hash = "$2b$12$YykzpzzmwSfqJNUt3nQo4uiA4GzBSy0xksvLOOmafZLk/Gvgxp.qe"
print("Verify admin123 ->", pwd_context.verify("admin123", stored_hash))
