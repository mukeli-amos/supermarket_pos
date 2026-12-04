
const sequelize = require('../config/sequelize');

const Product = require('./Product');
const Supplier = require('./Supplier');
const Unit = require('./Unit');
const Category = require('./Category');
const ProductUnit = require('./ProductUnit');

const Purchase = require('./Purchase');
const PurchaseItem = require('./PurchaseItem');

const Sale = require('./Sale');
const SaleItem = require('./SaleItem');
const Payment = require('./Payment');
const Customer = require('./Customer');

const StockMovement = require('./StockMovement');
const ProductBatch = require('./ProductBatch');

const Role = require('./Role');
const User = require('./User');
const CashSession = require('./CashSession');
const POSDevice = require('./POSDevice');

const Account = require('./Account');
const JournalEntry = require('./JournalEntry');
const JournalEntryLine = require('./JournalEntryLine');
const ExpenseCategory = require('./ExpenseCategory');
const Expense = require('./Expense');
const FiscalPeriod = require('./FiscalPeriod');
const BankAccount = require('./BankAccount');
const SupplierPayment = require('./SupplierPayment');

const Return = require('./Return');
const ReturnItem = require('./ReturnItem');
const TaxRate = require('./TaxRate');

const AuditLog = require('./AuditLog');
const SyncLog = require('./SyncLog');
const SystemSetting = require('./SystemSetting');

// Helper for defining one-to-many relationships.
// All current relationships use BIGINT id except POS device UUIDs.
function associate(parent, child, foreignKey, parentAlias, childAlias, key = 'id') {
  parent.hasMany(child, {
    foreignKey,
    as: childAlias,
    sourceKey: key
  });

  child.belongsTo(parent, {
    foreignKey,
    as: parentAlias,
    targetKey: key
  });
}

// ACCOUNT RELATIONSHIPS
associate(Account, Account, 'parent_account_id', 'parentAccount', 'subAccounts');
associate(Account, BankAccount, 'account_id', 'account', 'bankAccounts');
associate(Account, ExpenseCategory, 'account_id', 'account', 'expenseCategories');
associate(Account, JournalEntryLine, 'account_id', 'account', 'journalEntryLines');

// USER RELATIONSHIPS
associate(User, AuditLog, 'user_id', 'user', 'auditLogs');
associate(User, CashSession, 'user_id', 'user', 'cashSessions');
associate(User, Expense, 'user_id', 'user', 'expenses');
associate(User, JournalEntry, 'created_by', 'creator', 'createdJournalEntries');
associate(User, Purchase, 'user_id', 'user', 'purchases');
associate(User, Return, 'user_id', 'user', 'returns');
associate(User, Sale, 'user_id', 'user', 'sales');
associate(User, StockMovement, 'user_id', 'user', 'stockMovements');
associate(User, SupplierPayment, 'user_id', 'user', 'supplierPayments');

// ROLE RELATIONSHIP
associate(Role, User, 'role_id', 'role', 'users');

// PRODUCT RELATIONSHIPS
associate(Category, Product, 'category_id', 'category', 'products');
associate(Unit, Product, 'base_unit_id', 'baseUnit', 'baseProducts');
associate(Product, ProductUnit, 'product_id', 'product', 'productUnits');
associate(Unit, ProductUnit, 'unit_id', 'unit', 'productUnits');
associate(Product, PurchaseItem, 'product_id', 'product', 'purchaseItems');
associate(Product, SaleItem, 'product_id', 'product', 'saleItems');
associate(Unit, PurchaseItem, 'unit_id', 'unit', 'purchaseItems');
associate(Unit, SaleItem, 'unit_id', 'unit', 'saleItems');
associate(Product, ProductBatch, 'product_id', 'product', 'batches');
associate(PurchaseItem, ProductBatch, 'purchase_item_id', 'purchaseItem', 'batches');
associate(Product, ReturnItem, 'product_id', 'product', 'returnItems');
associate(Product, StockMovement, 'product_id', 'product', 'stockMovements');

// PURCHASE RELATIONSHIPS
associate(Supplier, Purchase, 'supplier_id', 'supplier', 'purchases');
associate(Purchase, PurchaseItem, 'purchase_id', 'purchase', 'items');
associate(Purchase, SupplierPayment, 'purchase_id', 'purchase', 'supplierPayments');
associate(Supplier, SupplierPayment, 'supplier_id', 'supplier', 'payments');

// SALES RELATIONSHIPS
associate(Sale, SaleItem, 'sale_id', 'sale', 'items');
associate(Sale, Payment, 'sale_id', 'sale', 'payments');
associate(Customer, Sale, 'customer_id', 'customer', 'sales');
associate(CashSession, Sale, 'cash_session_id', 'cashSession', 'sales');
associate(Sale, Return, 'sale_id', 'sale', 'returns');
associate(SaleItem, ReturnItem, 'sale_item_id', 'saleItem', 'returnItems');
associate(Return, ReturnItem, 'return_id', 'returnRecord', 'items');

// INVENTORY RELATIONSHIPS
associate(ProductBatch, StockMovement, 'batch_id', 'batch', 'stockMovements');

// ACCOUNTING RELATIONSHIPS
associate(FiscalPeriod, JournalEntry, 'fiscal_period_id', 'fiscalPeriod', 'journalEntries');
associate(JournalEntry, JournalEntryLine, 'journal_entry_id', 'journalEntry', 'lines');
associate(BankAccount, Expense, 'bank_account_id', 'bankAccount', 'expenses');
associate(ExpenseCategory, Expense, 'expense_category_id', 'expenseCategory', 'expenses');

// POS DEVICE RELATIONSHIPS
associate(
  POSDevice,
  Sale,
  'device_uuid',
  'device',
  'sales',
  'device_uuid'
);

associate(
  POSDevice,
  SyncLog,
  'device_uuid',
  'device',
  'syncLogs',
  'device_uuid'
);

// EXPORT
const models = {
  Product,
  Supplier,
  Unit,
  Category,
  ProductUnit,
  Purchase,
  PurchaseItem,
  Sale,
  SaleItem,
  Payment,
  Customer,
  StockMovement,
  ProductBatch,
  Role,
  User,
  CashSession,
  POSDevice,
  Account,
  JournalEntry,
  JournalEntryLine,
  ExpenseCategory,
  Expense,
  FiscalPeriod,
  BankAccount,
  SupplierPayment,
  Return,
  ReturnItem,
  TaxRate,
  AuditLog,
  SyncLog,
  SystemSetting
};

module.exports = {
  sequelize,
  ...models
};
