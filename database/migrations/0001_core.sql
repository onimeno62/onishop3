-- Migration 0001: store, catalog, people, documents, events and inventory provenance.
-- Connection requirement: PRAGMA foreign_keys = ON before opening the migration transaction.
CREATE TABLE schema_migrations (
  version INTEGER PRIMARY KEY CHECK (version > 0),
  name TEXT NOT NULL UNIQUE,
  applied_at_utc_us INTEGER NOT NULL CHECK (typeof(applied_at_utc_us) = 'integer')
);

CREATE TABLE stores (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL CHECK (length(trim(name)) > 0),
  default_currency_code TEXT NOT NULL DEFAULT 'IRR' CHECK (default_currency_code = 'IRR'),
  display_currency TEXT NOT NULL DEFAULT 'TOMAN' CHECK (display_currency IN ('TOMAN','RIAL')),
  created_at_utc_us INTEGER NOT NULL CHECK (typeof(created_at_utc_us) = 'integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK (typeof(updated_at_utc_us) = 'integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK (version > 0),
  UNIQUE (id)
);

CREATE TABLE app_metadata (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at_utc_us INTEGER NOT NULL CHECK (typeof(updated_at_utc_us) = 'integer')
);

CREATE TABLE units (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name_fa TEXT NOT NULL,
  name_en TEXT NOT NULL,
  dimension TEXT NOT NULL CHECK (dimension IN ('count','mass','length','volume','area','time','other')),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1))
);

INSERT INTO units(id,code,name_fa,name_en,dimension) VALUES
 ('unit-piece','piece','عدد','Piece','count'),
 ('unit-set','set','ست','Set','count'),
 ('unit-box','box','جعبه','Box','count'),
 ('unit-pack','pack','بسته','Pack','count'),
 ('unit-kg','kg','کیلوگرم','Kilogram','mass'),
 ('unit-g','g','گرم','Gram','mass'),
 ('unit-ton','ton','تن','Metric ton','mass'),
 ('unit-meter','m','متر','Meter','length'),
 ('unit-cm','cm','سانتی‌متر','Centimeter','length'),
 ('unit-liter','l','لیتر','Liter','volume'),
 ('unit-ml','ml','میلی‌لیتر','Milliliter','volume'),
 ('unit-m2','m2','متر مربع','Square meter','area');

CREATE TABLE warehouses (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  name TEXT NOT NULL CHECK (length(trim(name)) > 0),
  address TEXT,
  phone TEXT,
  notes TEXT,
  is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0,1)),
  is_archived INTEGER NOT NULL DEFAULT 0 CHECK (is_archived IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK (typeof(created_at_utc_us) = 'integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK (typeof(updated_at_utc_us) = 'integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK (version > 0),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX ux_warehouses_one_default ON warehouses(store_id) WHERE is_default=1 AND is_archived=0;

CREATE TABLE store_settings (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  setting_key TEXT NOT NULL,
  value_type TEXT NOT NULL CHECK (value_type IN ('text','integer','boolean','json')),
  value_text TEXT NOT NULL,
  version INTEGER NOT NULL DEFAULT 1 CHECK (version > 0),
  updated_at_utc_us INTEGER NOT NULL CHECK (typeof(updated_at_utc_us) = 'integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,setting_key),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT
);

CREATE TABLE modules (
  id TEXT PRIMARY KEY,
  module_key TEXT NOT NULL UNIQUE,
  name_fa TEXT NOT NULL,
  stage INTEGER NOT NULL CHECK(stage BETWEEN 1 AND 3)
);
CREATE TABLE store_modules (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  module_id TEXT NOT NULL,
  is_enabled INTEGER NOT NULL DEFAULT 1 CHECK(is_enabled IN (0,1)),
  configuration_json TEXT NOT NULL DEFAULT '{}',
  version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
  updated_at_utc_us INTEGER NOT NULL CHECK (typeof(updated_at_utc_us) = 'integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,module_id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(module_id) REFERENCES modules(id) ON DELETE RESTRICT
);

CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  parent_id TEXT,
  name TEXT NOT NULL CHECK(length(trim(name)) > 0),
  sort_order INTEGER NOT NULL DEFAULT 0,
  is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version>0),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,parent_id) REFERENCES categories(store_id,id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX ux_categories_name_parent ON categories(store_id,ifnull(parent_id,''),name) WHERE is_archived=0;

CREATE TABLE brands (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  name TEXT NOT NULL CHECK(length(trim(name))>0),
  is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version>0),
  UNIQUE(store_id,id),
  UNIQUE(store_id,name),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT
);

CREATE TABLE products (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  internal_code TEXT,
  name TEXT NOT NULL CHECK(length(trim(name))>0),
  category_id TEXT,
  brand_id TEXT,
  base_unit_id TEXT NOT NULL,
  quantity_precision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(quantity_precision)='integer' AND quantity_precision>=0),
  minimum_stock_qty INTEGER CHECK(minimum_stock_qty IS NULL OR (typeof(minimum_stock_qty)='integer' AND minimum_stock_qty>=0)),
  notes TEXT,
  is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version>0),
  UNIQUE(store_id,id),
  UNIQUE(store_id,internal_code),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,category_id) REFERENCES categories(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,brand_id) REFERENCES brands(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(base_unit_id) REFERENCES units(id) ON DELETE RESTRICT
);
CREATE INDEX ix_products_name ON products(store_id,name) WHERE is_archived=0;

CREATE TABLE product_unit_conversions (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  unit_id TEXT NOT NULL,
  numerator INTEGER NOT NULL CHECK(typeof(numerator)='integer' AND numerator>0),
  denominator INTEGER NOT NULL CHECK(typeof(denominator)='integer' AND denominator>0),
  quantity_precision INTEGER NOT NULL CHECK(typeof(quantity_precision)='integer' AND quantity_precision>=0),
  is_base_unit INTEGER NOT NULL DEFAULT 0 CHECK(is_base_unit IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,product_id,unit_id),
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(unit_id) REFERENCES units(id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX ux_product_one_base_conversion ON product_unit_conversions(store_id,product_id) WHERE is_base_unit=1;

CREATE TABLE product_barcodes (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  unit_id TEXT,
  barcode TEXT NOT NULL CHECK(length(trim(barcode))>0),
  barcode_type TEXT NOT NULL DEFAULT 'unknown' CHECK(barcode_type IN ('ean8','ean13','upc','code128','qr','weighted','custom','unknown')),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,barcode),
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(unit_id) REFERENCES units(id) ON DELETE RESTRICT
);

CREATE TABLE product_prices (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  price_kind TEXT NOT NULL CHECK(price_kind IN ('purchase_reference','sale_1','sale_2','sale_3')),
  amount_rial INTEGER NOT NULL CHECK(typeof(amount_rial)='integer' AND amount_rial>=0),
  effective_jy INTEGER NOT NULL CHECK(effective_jy>0),
  effective_jm INTEGER NOT NULL CHECK(effective_jm BETWEEN 1 AND 12),
  effective_jd INTEGER NOT NULL CHECK(effective_jd BETWEEN 1 AND 31),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  created_by TEXT,
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT
);
CREATE INDEX ix_product_prices_effective ON product_prices(store_id,product_id,price_kind,effective_jy,effective_jm,effective_jd);

CREATE TABLE product_warehouse_settings (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  warehouse_id TEXT NOT NULL,
  minimum_stock_qty INTEGER CHECK(minimum_stock_qty IS NULL OR (typeof(minimum_stock_qty)='integer' AND minimum_stock_qty>=0)),
  location_text TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,product_id,warehouse_id),
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,warehouse_id) REFERENCES warehouses(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE persons (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  person_kind TEXT NOT NULL DEFAULT 'normal' CHECK(person_kind IN ('normal','cash_customer')),
  display_name TEXT NOT NULL CHECK(length(trim(display_name))>0),
  company_name TEXT,
  national_id TEXT,
  credit_limit_rial INTEGER CHECK(credit_limit_rial IS NULL OR (typeof(credit_limit_rial)='integer' AND credit_limit_rial>=0)),
  default_sale_price_kind TEXT CHECK(default_sale_price_kind IS NULL OR default_sale_price_kind IN ('sale_1','sale_2','sale_3')),
  notes TEXT,
  is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version>0),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX ux_one_cash_customer ON persons(store_id) WHERE person_kind='cash_customer';

CREATE TABLE person_roles (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  person_id TEXT NOT NULL,
  role TEXT NOT NULL CHECK(role IN ('customer','supplier','employee','other')),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,person_id,role),
  FOREIGN KEY(store_id,person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE person_contacts (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  person_id TEXT NOT NULL,
  contact_type TEXT NOT NULL CHECK(contact_type IN ('phone','mobile','email','address','website','other')),
  contact_value TEXT NOT NULL,
  label TEXT,
  is_primary INTEGER NOT NULL DEFAULT 0 CHECK(is_primary IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT
);
CREATE INDEX ix_person_contacts_person ON person_contacts(store_id,person_id);

CREATE TABLE documents (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_type TEXT NOT NULL CHECK(document_type IN ('sale','purchase','sales_return','supplier_return','transfer','stock_adjustment','cash_expense','receipt','payment','opening_balance','proforma','other')),
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','finalized')),
  final_number TEXT,
  document_jy INTEGER NOT NULL CHECK(document_jy>0),
  document_jm INTEGER NOT NULL CHECK(document_jm BETWEEN 1 AND 12),
  document_jd INTEGER NOT NULL CHECK(document_jd BETWEEN 1 AND 31),
  effective_jy INTEGER,
  effective_jm INTEGER,
  effective_jd INTEGER,
  person_id TEXT,
  warehouse_id TEXT,
  subtotal_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(subtotal_rial)='integer' AND subtotal_rial>=0),
  line_discount_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(line_discount_rial)='integer' AND line_discount_rial>=0),
  document_discount_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(document_discount_rial)='integer' AND document_discount_rial>=0),
  tax_total_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(tax_total_rial)='integer' AND tax_total_rial>=0),
  total_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(total_rial)='integer' AND total_rial>=0),
  notes TEXT,
  finalized_event_id TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  created_by TEXT,
  updated_by TEXT,
  version INTEGER NOT NULL DEFAULT 1 CHECK(version>0),
  UNIQUE(store_id,id),
  UNIQUE(store_id,final_number),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,warehouse_id) REFERENCES warehouses(store_id,id) ON DELETE RESTRICT,
  CHECK((effective_jy IS NULL AND effective_jm IS NULL AND effective_jd IS NULL) OR
        (effective_jy>0 AND effective_jm BETWEEN 1 AND 12 AND effective_jd BETWEEN 1 AND 31))
);

CREATE TABLE document_lines (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_id TEXT NOT NULL,
  line_no INTEGER NOT NULL CHECK(line_no>0),
  line_type TEXT NOT NULL CHECK(line_type IN ('product','service','fee','note')),
  product_id TEXT,
  description TEXT NOT NULL DEFAULT '',
  quantity_scaled INTEGER CHECK(quantity_scaled IS NULL OR (typeof(quantity_scaled)='integer' AND quantity_scaled>0)),
  quantity_precision_snapshot INTEGER CHECK(quantity_precision_snapshot IS NULL OR quantity_precision_snapshot>=0),
  unit_id TEXT,
  conversion_numerator INTEGER CHECK(conversion_numerator IS NULL OR (typeof(conversion_numerator)='integer' AND conversion_numerator>0)),
  conversion_denominator INTEGER CHECK(conversion_denominator IS NULL OR (typeof(conversion_denominator)='integer' AND conversion_denominator>0)),
  unit_price_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(unit_price_rial)='integer' AND unit_price_rial>=0),
  line_discount_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(line_discount_rial)='integer' AND line_discount_rial>=0),
  tax_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(tax_rial)='integer' AND tax_rial>=0),
  line_total_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(line_total_rial)='integer' AND line_total_rial>=0),
  cost_at_sale_rial INTEGER CHECK(cost_at_sale_rial IS NULL OR (typeof(cost_at_sale_rial)='integer' AND cost_at_sale_rial>=0)),
  original_document_line_id TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,document_id,line_no),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(unit_id) REFERENCES units(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,original_document_line_id) REFERENCES document_lines(store_id,id) ON DELETE RESTRICT,
  CHECK((line_type='product' AND product_id IS NOT NULL AND quantity_scaled IS NOT NULL AND unit_id IS NOT NULL
         AND quantity_precision_snapshot IS NOT NULL AND conversion_numerator IS NOT NULL AND conversion_denominator IS NOT NULL)
     OR line_type<>'product')
);

CREATE TABLE sales_document_details (
  document_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  payment_terms TEXT NOT NULL DEFAULT 'immediate' CHECK(payment_terms IN ('immediate','credit','installment','mixed')),
  UNIQUE(store_id,document_id),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT
);
CREATE TABLE purchase_document_details (
  document_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  supplier_invoice_reference TEXT,
  extra_cost_allocation_method TEXT NOT NULL DEFAULT 'by_line_value' CHECK(extra_cost_allocation_method IN ('by_line_value','by_quantity','manual')),
  UNIQUE(store_id,document_id),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT
);
CREATE TABLE return_document_details (
  document_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  return_direction TEXT NOT NULL CHECK(return_direction IN ('customer_to_store','store_to_supplier')),
  original_document_id TEXT NOT NULL,
  reason TEXT NOT NULL,
  UNIQUE(store_id,document_id),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,original_document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT
);
CREATE TABLE transfer_document_details (
  document_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  source_warehouse_id TEXT NOT NULL,
  destination_warehouse_id TEXT NOT NULL,
  UNIQUE(store_id,document_id),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,source_warehouse_id) REFERENCES warehouses(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,destination_warehouse_id) REFERENCES warehouses(store_id,id) ON DELETE RESTRICT,
  CHECK(source_warehouse_id<>destination_warehouse_id)
);
CREATE TABLE expense_document_details (
  document_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  expense_description TEXT NOT NULL,
  recipient_person_id TEXT,
  cashbox_financial_account_id TEXT,
  UNIQUE(store_id,document_id),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,recipient_person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE business_events (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_id TEXT,
  event_type TEXT NOT NULL CHECK(event_type IN ('document_finalized','document_reversed','payment_confirmed','payment_reversed','cheque_status_changed','financial_transfer','period_closed','period_reopened','opening_balance','master_data_changed','cost_recalculation_adjustment','system_adjustment')),
  idempotency_key TEXT NOT NULL,
  payload_hash TEXT NOT NULL,
  effective_jy INTEGER NOT NULL CHECK(effective_jy>0),
  effective_jm INTEGER NOT NULL CHECK(effective_jm BETWEEN 1 AND 12),
  effective_jd INTEGER NOT NULL CHECK(effective_jd BETWEEN 1 AND 31),
  stable_posting_sequence INTEGER,
  reverses_event_id TEXT,
  algorithm_version TEXT,
  schema_version INTEGER NOT NULL DEFAULT 1 CHECK(schema_version>0),
  recorded_at_utc_us INTEGER NOT NULL CHECK(typeof(recorded_at_utc_us)='integer'),
  actor_id TEXT,
  UNIQUE(store_id,id),
  UNIQUE(store_id,idempotency_key),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,reverses_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX ux_business_event_stable_sequence ON business_events(store_id,stable_posting_sequence) WHERE stable_posting_sequence IS NOT NULL;

CREATE TABLE document_revisions (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  revision_no INTEGER NOT NULL CHECK(revision_no>0),
  snapshot_json TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,document_id,revision_no),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE numbering_sequences (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_type TEXT NOT NULL,
  scope_key TEXT NOT NULL DEFAULT 'default',
  prefix TEXT NOT NULL DEFAULT '',
  next_number INTEGER NOT NULL CHECK(typeof(next_number)='integer' AND next_number>0),
  padding_width INTEGER NOT NULL DEFAULT 0 CHECK(padding_width>=0),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,document_type,scope_key),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT
);

CREATE TABLE financial_periods (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  name TEXT NOT NULL,
  start_jy INTEGER NOT NULL CHECK(start_jy>0),
  start_jm INTEGER NOT NULL CHECK(start_jm BETWEEN 1 AND 12),
  start_jd INTEGER NOT NULL CHECK(start_jd BETWEEN 1 AND 31),
  end_jy INTEGER NOT NULL CHECK(end_jy>0),
  end_jm INTEGER NOT NULL CHECK(end_jm BETWEEN 1 AND 12),
  end_jd INTEGER NOT NULL CHECK(end_jd BETWEEN 1 AND 31),
  status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open','closed')),
  closed_event_id TEXT,
  reopened_event_id TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,closed_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,reopened_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  CHECK((start_jy,start_jm,start_jd)<=(end_jy,end_jm,end_jd))
);

CREATE TABLE stock_movements (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  document_line_id TEXT,
  product_id TEXT NOT NULL,
  warehouse_id TEXT NOT NULL,
  movement_type TEXT NOT NULL CHECK(movement_type IN ('opening_in','purchase_in','sale_out','sales_return_in','supplier_return_out','transfer_out','transfer_in','adjustment_in','adjustment_out')),
  quantity_delta INTEGER NOT NULL CHECK(typeof(quantity_delta)='integer' AND quantity_delta<>0),
  effective_jy INTEGER NOT NULL CHECK(effective_jy>0),
  effective_jm INTEGER NOT NULL CHECK(effective_jm BETWEEN 1 AND 12),
  effective_jd INTEGER NOT NULL CHECK(effective_jd BETWEEN 1 AND 31),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,document_line_id) REFERENCES document_lines(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,warehouse_id) REFERENCES warehouses(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE inventory_origin_layers (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  initial_warehouse_id TEXT NOT NULL,
  purchase_document_line_id TEXT,
  origin_kind TEXT NOT NULL CHECK(origin_kind IN ('purchase','opening','positive_adjustment','sales_return')),
  received_quantity INTEGER NOT NULL CHECK(typeof(received_quantity)='integer' AND received_quantity>0),
  created_by_event_id TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,initial_warehouse_id) REFERENCES warehouses(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,purchase_document_line_id) REFERENCES document_lines(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,created_by_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  CHECK((origin_kind='purchase' AND purchase_document_line_id IS NOT NULL) OR
        (origin_kind<>'purchase' AND purchase_document_line_id IS NULL))
);

CREATE TABLE inventory_origin_allocations (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  origin_layer_id TEXT NOT NULL,
  stock_movement_id TEXT NOT NULL,
  allocation_type TEXT NOT NULL CHECK(allocation_type IN ('consumption','sales_return_restore','supplier_return')),
  related_allocation_id TEXT,
  quantity INTEGER NOT NULL CHECK(typeof(quantity)='integer' AND quantity>0),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,origin_layer_id) REFERENCES inventory_origin_layers(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,stock_movement_id) REFERENCES stock_movements(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,related_allocation_id) REFERENCES inventory_origin_allocations(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE inventory_origin_transfers (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  origin_layer_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  source_movement_id TEXT NOT NULL,
  destination_movement_id TEXT NOT NULL,
  source_warehouse_id TEXT NOT NULL,
  destination_warehouse_id TEXT NOT NULL,
  quantity INTEGER NOT NULL CHECK(typeof(quantity)='integer' AND quantity>0),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,origin_layer_id) REFERENCES inventory_origin_layers(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,source_movement_id) REFERENCES stock_movements(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,destination_movement_id) REFERENCES stock_movements(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,source_warehouse_id) REFERENCES warehouses(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,destination_warehouse_id) REFERENCES warehouses(store_id,id) ON DELETE RESTRICT,
  CHECK(source_warehouse_id<>destination_warehouse_id)
);
