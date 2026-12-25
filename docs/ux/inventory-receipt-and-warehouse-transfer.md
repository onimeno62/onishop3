# UX proposal: inventory receipt and inter-warehouse transfer

**Status:** Stage 1 product/domain rules and canonical receipt/transfer lifecycles are approved. Structural wireframes and behavior/state mappings for the receipt and transfer form surfaces were owner-approved on 2026-11-25; visual specifications for the receipt and transfer forms were owner-approved in UX-06 Package §§18.9–18.10. The purchase-receipt-from-invoice and transfer dispatch/destination/discrepancy visual applications remain Draft pending owner review. Implementation and ledger representation remain out of scope.  
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.  
**Scope:** Interaction and behavior for receiving stock into one warehouse and transferring stock between two distinct warehouses. Costing/accounting formulas, document numbering, domain implementation, and visual styling are out of scope.

## 1. Shared principles

Both workflows are canonical inventory-document flows. Product details and warehouse details provide entry points and context only; they must not implement separate stock logic.

- One document may contain multiple product/variant lines.
- Only stock-managed products and exact stock-managed variants are eligible. Services and non-stock items are excluded.
- Quantities must be positive and respect configured unit precision.
- Availability and stock balances come from authoritative inventory/domain data. The UI must not calculate or mutate stock independently.
- Saving a draft does not change stock.
- Finalization revalidates all relevant data and applies the complete document atomically: all lines or none.
- Finalized documents are immutable. Corrections use an appropriate linked reversal/correction document.
- Preserve entered data on validation/save failures wherever possible.
- Never display unavailable or stale stock as zero.
- Preserve originating product/warehouse, selected tab, filters, and scroll context for return navigation.
- In simple store mode, use the system-managed «موجودی فروشگاه» context; do not require a separate warehouse or physical locations.
- Detailed physical locations are optional. When disabled, the workflow operates at warehouse level.

## 2. Inventory receipt

### 2.1 Purpose and boundary

The receipt workflow records stock entering a stock-holding context. It must be distinguished from a purchase invoice and from a stock adjustment.

**Approved workflow boundary (see §5.1 for the controlling Stage 1 rules):
- A finalized receipt must link to a finalized purchase invoice with outstanding eligible quantities (D-168). A draft or unfinalized purchase invoice is not sufficient for receipt finalization.
- The receipt records actual received quantities and their stock destination.
- Supplier payable, purchase price, purchase-cost allocation, freight, and other financial postings remain owned by the purchase/accounting workflow. Do not duplicate them as receipt-form fields or create a second supplier balance entry.
- Ordinary receipt requires a finalized purchase invoice reference (D-168). The only no-purchase-reference path is the authorized guided opening-inventory/setup workflow. Stage 1 has no generic “other stock increase” receipt reason.
- Customer returns, sales returns, transfers, and stocktake corrections use their own canonical document types, not the receipt form.

Partial receipts are separate receipt documents linked to the same finalized purchase invoice; each posts only the quantity physically received in that delivery (D-168).

### 2.2 Entry points and context

- Warehouse details > Receive stock: preselect current warehouse as destination.
- Product details > Inventory > Receive stock: preselect product; require destination warehouse or the simple-store stock context.
- Purchase document > Receive goods: preselect purchase reference and destination where known.
- Simple store mode: preselect «موجودی فروشگاه» and hide inapplicable warehouse/location selection.

Destination changes must be explicit, permission-checked, and visible in the review step.

### 2.3 Form structure

Use one staged document workflow:

1. Document context and destination.
2. Optional purchase reference or supported receipt reason.
3. Product and variant lines.
4. Optional destination location per line, when detailed locations are enabled.
5. Review.
6. Save draft or finalize receipt.

**Header fields**
- Document date/time, defaulted from the app's local date; editable only if domain rules permit backdating.
- Destination warehouse or «موجودی فروشگاه».
- Optional purchase document/reference.
- Receipt reason, required when no purchase reference is attached; values must come from supported domain options.
- Optional external reference/delivery-note number, if supported.
- Optional note.
- System-managed document status.

If a purchase reference is selected, show supplier/reference summary read-only and provide navigation to the purchase document where permitted. Do not add supplier accounting fields to this form.

### 2.4 Receipt lines

Search by product name, internal code, or barcode. Each line contains:
- Product identity.
- Exact variant selector when the product has variants.
- Received quantity and its unit.
- Optional destination physical location, if location management is enabled.
- Optional line note, if supported.

Rules:
- Prevent adding services and non-stock products.
- Require exact variant selection; do not receive into an ambiguous parent-product aggregate.
- If linked to a purchase, show expected/ordered quantity and previously received quantity where available. Do not silently cap or rewrite the entered quantity.
- For a linked purchase, show ordered, previously received, remaining, and this-delivery quantities. Partial receipt is allowed; any quantity above the remaining expected amount is blocked. Stage 1 has no excess-receipt override.
- Prevent duplicate lines from obscuring totals; consolidate safely or distinguish them clearly.
- Lines may be removed while draft.
- Quantity must be positive and conform to configured unit precision.
- A selected destination location must belong to the selected warehouse and be active.
- If no exact location is selected, record stock in the warehouse-level unallocated bucket, not in a fabricated physical location.

### 2.5 Review and lifecycle

Before finalization show destination, purchase reference/reason, all product/variant lines, quantities and units, destination locations/unallocated status, and any variance from linked purchase expectations. State clearly that finalization posts the received quantities to stock.

**Save draft**
- No stock effect.
- Draft can be resumed, edited, or cancelled.
- On resume, refresh reference status, destination eligibility, and relevant purchase quantities.

**Finalize receipt**
- Revalidate product/variant eligibility, destination and location status, quantity precision, purchase-reference state, and applicable domain rules.
- Apply all lines atomically. Never partially post a multi-line receipt.
- After success, show document reference/status, return to origin, and refresh inventory, movements, and documents.
- Do not report success or show stock as changed before persistence/finalization succeeds.

### 2.6 Validation and exceptional states

- Missing destination: require a valid destination.
- Inactive/unauthorized destination: block selection and explain why.
- Missing/unsupported receipt reason without purchase reference: block continuation.
- Purchase reference unavailable, cancelled, fully received, or otherwise ineligible: show its current state and apply domain rules; never assume eligibility.
- Service/non-stock product: prevent adding.
- Missing variant: require exact variant.
- Zero, negative, or excessive precision: line-level error.
- Duplicate line: safely consolidate or explain without losing quantities.
- Inactive or foreign-warehouse destination location: reject.
- Purchase quantity mismatch: allow a partial delivery and keep the outstanding quantity visible; block over-receipt above the remaining expected quantity without an override.
- Stock/reference changed while open: refresh and revalidate before finalization.
- Offline/partial data failure: preserve draft; do not finalize if required authoritative checks cannot complete.
- Save/finalization failure: no partial stock change; retain entered data where possible.
- Unsaved changes: use standard leave-confirmation behavior.

### 2.7 Receipt acceptance criteria

- Same canonical workflow is used from all entry points.
- Warehouse context is prefilled correctly; product context is preselected when applicable.
- «موجودی فروشگاه» works as destination in simple mode.
- Multiple product/variant lines are supported.
- Services/non-stock products are excluded; exact variants are required.
- Quantity and unit precision are validated.
- Optional location belongs to the destination warehouse and is active.
- No location means unallocated warehouse stock.
- Purchase accounting/costs are not duplicated by receipt.
- Drafts do not change stock; finalization revalidates and is atomic.
- Failed finalization never leaves partial stock changes.
- Finalized receipt is read-only; correction uses an appropriate linked document.
- Return navigation restores origin and refreshes only after success.

## 3. Inter-warehouse transfer

### 3.1 Purpose and boundary

This workflow moves existing stock from one separately managed warehouse to another. It is not a purchase, sale, supplier receipt, or internal location transfer.

- Source and destination warehouses must differ.
- Stage 1 prohibits negative stock.
- Transfer must be traceable from both warehouse histories and product movement history.
- Internal movements within one warehouse continue to use the approved internal-location transfer form in warehouse-details.md.

**Approved Stage 1 lifecycle:** inter-warehouse transfers always use a two-step dispatch/receipt lifecycle. The source warehouse dispatches the goods; the destination separately confirms the actual quantity received. A configurable choice between one-step and two-step transfer is intentionally excluded from Stage 1 because it would require two parallel document lifecycles, stock-posting rules, status models, discrepancy handling, and reporting paths. Dispatched-but-not-yet-received quantities are treated as in transit and are unavailable for sale or another transfer. The exact ledger representation and posting treatment remain domain decisions; this UX approval does not prescribe a database or accounting implementation.

### 3.2 Entry points and context

- Source warehouse > Transfer to another warehouse: preselect current warehouse as source.
- Destination warehouse > Receive from another warehouse: preselect current warehouse as destination; user selects/identifies the incoming transfer.
- Product details > Inventory > Transfer: preselect product; require source and destination.
- Simple store mode: do not expose inter-warehouse transfer when separate warehouses are disabled; use the «موجودی فروشگاه» context and supported stock workflows.

Endpoint changes are explicit and permission-checked. Source and destination cannot be the same.

### 3.3 Create transfer form

**Header**
- Source warehouse.
- Destination warehouse.
- Transfer date/time, subject to backdating rules.
- Optional reference/reason and note, if supported.
- System-managed status.

When launched from a warehouse, prefill the corresponding endpoint. Do not infer the other endpoint. When launched from product details, require both.

**Product/variant lines**

One document supports multiple lines sharing the same source and destination warehouses. Each line shows:
- Product and exact variant identity.
- Available quantity at source.
- Quantity to transfer and unit.
- Optional source and destination physical locations when detailed locations are enabled.
- Optional line note, if supported.

Rules:
- Only stock-managed products/variants are eligible; exact variant is mandatory where applicable.
- Quantity must be positive, respect unit precision, and not exceed transferable source stock.
- Revalidate when source, product, variant, location, or quantity changes. Never silently reduce entered quantity.
- If a source location is selected, validate availability at that location.
- If no source location is selected while detailed locations are enabled, do not silently consume from arbitrary physical locations. Use unallocated stock only if available and explicitly supported; otherwise require a source location or a defined allocation workflow.
- Destination location is optional; if omitted, receive into destination unallocated stock.
- Selected locations must be active and belong to their respective warehouses.
- If stock is spread across multiple source locations, do not silently aggregate and choose locations. Require explicit source-location selection or a clearly defined allocation workflow.

### 3.4 Review, dispatch, and destination receipt

Before dispatch show source and destination clearly, every product/variant line with quantity/unit, source availability/location, destination location or unallocated status, and validation warnings.

**Save draft**
- No stock effect.
- Draft can be resumed, edited, or cancelled.
- On resume, refresh source availability and endpoint/location eligibility.

**Dispatch**
- Require explicit confirmation.
- Revalidate source stock, product/variant eligibility, endpoints, locations, quantity precision, and permissions.
- Apply source-side dispatch atomically for all lines.
- Make dispatched quantities unavailable at source and track them as in transit if the domain supports that concept.
- Create one immutable transfer reference for destination receipt.
- If any line fails validation, dispatch none.

**Receive at destination**
- Destination opens incoming transfers or the specific transfer reference.
- Show expected lines/quantities as read-only expectations.
- Record actual received quantity per line. Partial receipt is permitted only if domain rules support it.
- Record shortages, excesses, or damaged quantities explicitly; never silently adjust.
- Confirm destination locations per line when enabled; otherwise receive into unallocated destination stock.
- Review actual quantities and discrepancies before confirmation.
- On success, atomically post received quantities to destination stock and reconcile in-transit balance according to approved discrepancy rules.
- A transfer with remaining in-transit quantity stays open/partially received.
- Once fully received or otherwise resolved, show final status and retain history in both warehouses.

The accounting for shortage, excess, damage, and cancellation after dispatch requires domain approval. UX must capture discrepancies but must not invent write-off, supplier claim, or adjustment postings.

### 3.5 Transfer status presentation proposal (labels/layout remain unapproved)

- Draft: editable/cancellable; no stock effect.
- Dispatched / In transit: source dispatch succeeded; destination has not fully confirmed receipt; outstanding quantity is tracked separately from available stock.
- Partially received: some destination quantities confirmed; remaining quantity stays in transit.
- Received: all expected quantities resolved and destination receipt confirmed.
- Cancelled: permitted before dispatch only, unless a separately approved reversal/return-in-transit workflow exists.
- Discrepancy / exception: review state for shortage, excess, damage, or unresolved quantity; not itself a stock movement.

These statuses follow the approved two-step Stage 1 lifecycle. The precise ledger treatment of in-transit inventory and discrepancy accounting remains open.

### 3.6 Validation and exceptional states

- Missing source/destination: require both.
- Same source and destination: block.
- Inactive/unauthorized warehouse: block.
- Insufficient source stock: block dispatch and show current available quantity.
- Service/non-stock product: prevent adding.
- Missing variant: require exact variant.
- Invalid quantity/precision: line-level error.
- Invalid source/destination location: reject and explain ownership/status.
- Stock changed after review: refresh and require correction.
- Destination quantity above dispatched quantity: always block in Stage 1; destination receipt cannot create stock beyond the dispatched quantity.
- Destination quantity below dispatched quantity: record explicit discrepancy; do not silently close or write off.
- Partial receipt: preserve outstanding in-transit quantity and status.
- Cancellation after dispatch: block ordinary cancellation; require approved traceable reversal/return workflow.
- Offline: drafts may be saved locally if persistence succeeds; dispatch/receipt confirmation follows supported transaction rules. Do not claim finalization/synchronization that did not occur.
- Failure: no partial line posting; preserve data and provide retry.
- Partial data load: do not treat missing stock or transfer lines as zero/empty.

### 3.7 Transfer acceptance criteria

- One transfer has one source and one destination warehouse, which must differ.
- Multiple product/variant lines are supported.
- Only stock-managed products/variants are eligible; exact variant selection is mandatory where relevant.
- Source availability is shown and authoritatively revalidated before dispatch.
- Quantity precision and source sufficiency are enforced.
- Optional locations belong to their respective warehouses and are active.
- Omitted destination location maps to unallocated destination stock.
- Drafts have no stock effect.
- Dispatch applies all source lines atomically or none.
- Destination receipt is separately traceable; partial receipt only if domain rules permit.
- Discrepancies are explicit; no silent write-off or excess posting.
- In-transit quantity is not shown as available stock.
- Finalized stages are immutable; corrections use traceable documents.
- Both warehouses and product movement history expose the same transfer reference.
- Offline, loading, permission, and failure states are distinguishable.
- Return navigation restores the exact originating context.

## 4. Shared navigation and accessibility

- Focus order: document context → line search → line fields → review → primary action.
- After adding a line, return focus to product search for efficient repeated entry.
- On validation failure, focus/navigate to the first invalid field and preserve all other lines.
- Announce quantity/unit and validation errors for assistive technology.
- Support Persian RTL and Jalali dates under app localization rules.
- Avoid dense multi-column forms on narrow screens; expandable line details must not hide validation status.
- Destructive actions (cancel draft/discard changes) use standard confirmation.
- Do not rely on color alone to distinguish statuses.

## 5. Approved Stage 1 product/domain rules

All rules in this section are approved product decisions for Stage 1.

### 5.1 Receipt scope and purchase relationship

D-167 confirms that invoice finalization is financial recognition only; physical quantity enters stock only through this receipt workflow. D-168 requires a finalized purchase invoice before receipt finalization and defines the WAC trigger at actual receipt.

1. **Separate receipt document:** purchase invoice finalization does not automatically increase stock. Actual goods receipt is recorded in a distinct receipt document linked to a finalized purchase invoice. This keeps financial recognition and physical arrival independently traceable (D-167/D-168).
2. **Multiple deliveries:** one purchase may have multiple receipt documents. Each receipt records only the quantities physically received in that delivery; the purchase shows cumulative received and remaining quantities.
3. **Over-receipt:** block receipt quantities above the remaining expected quantity in Stage 1. The user must correct the purchase first; do not add an override path initially.
4. **Standalone receipt:** do not provide a general-purpose “other stock increase” reason in Stage 1. Opening stock is handled by the guided initial inventory/setup workflow. Returns, transfers, and stocktake corrections retain their own document types.
5. **No purchase reference:** only allow a receipt when it is explicitly created by an authorized opening-inventory/setup workflow. Ordinary receipt entry requires a finalized purchase invoice reference (D-168).
6. **Receipt date:** default to current local date/time. Backdating is disabled in Stage 1 to avoid ambiguous historical stock and cost reconstruction.

### 5.2 Receipt form interaction detail

Recommended compact mobile flow:

1. **Destination and purchase:** destination is prefilled from the entry point; select an eligible finalized purchase invoice with outstanding quantities. Show supplier, purchase reference, purchase date, and remaining receivable quantities as read-only context.
2. **Add products:** search by name, internal code, or barcode. For purchase-linked receipts, default the product list to outstanding purchase lines; allow adding only eligible lines from that purchase.
3. **Enter actual received quantity:** show ordered quantity, previously received quantity, remaining quantity, and this-delivery quantity together. Do not prefill the delivery quantity with the entire remaining quantity when that could imply a physical count; use an empty/neutral input with a clear unit.
4. **Destination placement:** if detailed locations are enabled, choose an active location per line; otherwise use the warehouse-level unallocated stock.
5. **Review:** show destination, purchase reference, line quantities, cumulative received quantity, and remaining quantity after this receipt.
6. **Save draft / Finalize receipt:** draft does not affect stock. Finalization revalidates the purchase and destination and posts all lines atomically.

Line interaction:
- Product search result identifies product and variant distinctly.
- A variant product requires a specific variant line; parent aggregate is not receivable.
- Each line is a compact expandable row/card. Collapsed state shows product/variant, this-delivery quantity, and validation status; expanded state shows expected, previously received, remaining, destination location, and note.
- Adding a product already present in the draft focuses the existing line instead of silently creating a duplicate.
- Removing a line is allowed only in draft.
- Changing destination after lines exist requires revalidating all destination locations; invalid selections are cleared with an explanation, never silently reassigned.
- Review action is unavailable while any line is invalid or has no positive quantity.
- After successful finalization, return to the originating page and refresh stock, movements, purchase received quantities, and document lists.

### 5.3 Recommended inter-warehouse transfer ledger and discrepancy behavior

1. **At dispatch:** reduce source available stock and increase a distinct in-transit balance by the dispatched quantity in one atomic transaction. In-transit stock is not available for sale, reservation, or another transfer.
2. **At destination receipt:** move the confirmed good quantity from in-transit to destination stock atomically. Never add destination stock before the destination confirms physical receipt.
3. **Partial receipt:** allow partial receipt. The unreceived balance remains in transit and the transfer remains open.
4. **Shortage:** record the short quantity as an unresolved discrepancy. Do not silently write it off or mark the transfer fully received. A separately authorized discrepancy-resolution document/action is required before the in-transit balance can be cleared.
5. **Damage:** record damaged quantity separately from good received quantity. Damaged goods do not enter saleable stock. Keep their quantity in a pending-disposition state until an authorized disposition (return to source, repair/usable conversion where supported, or stock write-off through the appropriate correction document) is recorded.
6. **Excess:** block confirmation above the dispatched quantity. The destination cannot create stock merely by reporting more than the source dispatched.
7. **Cancellation after dispatch:** ordinary cancellation is prohibited. Use a linked reverse transfer/return movement, with dispatch and destination receipt steps, to return goods.
8. **Source locations:** one transfer line uses one source location. If stock must be taken from multiple locations, create separate lines for the same product/variant, one per source location. This avoids hidden allocation logic in Stage 1.
9. **Permissions:** in the single-user Stage 1, the store owner/operator may create, dispatch, receive, and resolve discrepancies. Keep capability boundaries in the domain model so role-based permissions can be introduced later without redesigning the UX.
10. **Dates:** dispatch and receipt timestamps are system-generated and not backdatable in Stage 1. Notes can explain a delayed physical movement without falsifying event time.

These rules are designed to preserve stock traceability. They do not prescribe database tables or general-ledger accounting.

### 5.4 Transfer form interaction detail

- Transfer creation has one source and one destination selected before product lines are added.
- The product search is scoped to stock available at the selected source.
- Each line identifies one product/variant and one source location (or the unallocated source bucket); a second source location for the same product requires a separate line.
- The review screen summarizes total line count, source, destination, and quantities by product/unit; never add heterogeneous units into one grand total.
- Dispatch confirmation clearly states that source available stock will decrease and the dispatched quantity will become unavailable while in transit.
- The destination receives an incoming-transfer card with source, transfer reference, dispatch time, expected lines, and outstanding quantities.
- Receipt entry records good quantity and damaged quantity separately per line. The sum of good + damaged + unresolved shortage must not exceed dispatched quantity.
- Partial receipt leaves the outstanding quantity visible and the transfer open.
- A discrepancy resolution action is separate from ordinary receipt confirmation and must show the exact effect before confirmation.
- Both dispatch and receipt are atomic across the submitted lines. A failed operation changes no subset of lines.
- Destination receipt is not available to the source operator as a substitute for destination confirmation; the receiving step is explicitly performed from the destination context.

## 5.5 Remaining implementation clarifications

The Stage 1 product behavior is approved. The following details must be resolved during domain design without changing the approved user-facing rules:

1. Exact data/ledger representation for in-transit, damaged, and unresolved discrepancy quantities.
2. Exact supported reason codes and audit metadata for opening-inventory setup.
3. Atomic transaction boundaries, idempotency, and retry behavior for dispatch, receipt, and discrepancy resolution.
4. Exact capability/permission identifiers and audit events, preserving the approved single-user Stage 1 behavior.

## 6. Out of scope

- Purchase pricing, supplier balance, weighted-average costing, freight/cost allocation, tax/accounting postings.
- Stocktake, adjustment, returns, waste, and internal-location transfer forms.
- Visual styling beyond the bounded §7 addendum; shared tokens are governed by D-146 and the approved screen compositions remain in UX-06 Package §§18.9–18.10.
- Flutter implementation and domain/database schema.


## ۷. اعمال بصری رسید موجودی و انتقال بین انبارها — Draft تکمیلی برای بازبینی مالک

**دامنه:** تکمیل ظاهر مسیر «رسید از فاکتور خرید» و سطح‌های dispatch/دریافت/مغایرت انتقال. ترکیب و رفتار مصوب فرم رسید و فرم انتقال در Package §§18.9–18.10 حفظ می‌شوند؛ این بخش جایگزین چرخه عمر یا وضعیت‌های پیشنهادی سند نیست.

### ۷.۱ رسید کالا از فاکتور خرید

- سربرگ فرم، مقصد انبار و مرجع خرید را در یک گروه خلاصه و قابل اسکن نشان دهد. تأمین‌کننده/شماره مرجع فقط اطلاعات خواندنی سند مبدأ هستند.
- برای هر ردیف، هویت کالا/تنوع در بالا و مقدار مورد انتظار، قبلاً دریافت‌شده، باقیمانده و مقدار این تحویل در سلسله‌مراتب جدا نمایش داده شوند؛ مقدارهای مورد انتظار با مقدار واقعی دریافت‌شده ادغام نشوند.
- مکان مقصد فقط در صورت فعال‌بودن مدیریت مکان نمایش داده شود؛ نبود مکان به‌عنوان «تخصیص‌نیافته در انبار» معرفی شود، نه محل ساختگی.
- مرحله بازبینی، خلاصه مقصد، مرجع خرید، ردیف‌ها، مقدارها و هر مغایرت مجاز را در سطح Surface ثانویه نشان دهد. دکمه نهایی‌سازی از ذخیره پیش‌نویس متمایز باشد.
- هیچ مبلغ خرید، هزینه حمل، مانده تأمین‌کننده یا فیلد حسابداری در رسید بصری اضافه نشود؛ این اطلاعات در گردش خرید/مالی مالک خود باقی می‌مانند.

### ۷.۲ انتقال — اعزام، دریافت مقصد و مغایرت

- در سربرگ، مبدأ و مقصد در دو بلوک هم‌تراز و با نشانه جهت/مسیر واضح نمایش داده شوند؛ در RTL مبدأ در سمت راست و مقصد در سمت چپِ جریان بصری قرار گیرد، اما برچسب صریح هر دو الزامی است.
- در مرحله اعزام، موجودی قابل انتقال مبدأ و مقدار اعزام در هر ردیف جدا باشند. وضعیت «در مسیر» با برچسب و آیکون مستقل نمایش داده شود و به‌عنوان موجودی قابل فروش یا قابل انتقال مجدد نشان داده نشود.
- در مرحله دریافت مقصد، مقدار اعزام‌شده و مقدار واقعاً دریافت‌شده در دو ستون/ردیف مجزا نمایش داده شوند. وضعیت‌های سالم، آسیب‌دیده و کسری در گروه‌های مستقل با متن و رنگ معنایی نمایش یابند؛ هیچ مقدار اضافه‌ای به‌صورت خودکار پذیرفته نشود.
- صفحه مغایرت، سند انتقال و ردیف مربوط را در بالای صفحه نشان دهد؛ مقدار اختلاف، نوع مغایرت و اقدام مجاز از یکدیگر تفکیک شوند. جزئیات حل مغایرت فقط در حدود رفتار مصوب نمایش داده شوند؛ اثر حسابداری/دفترکل اختراع نشود.
- وضعیت‌های چرخه انتقال که در §3.5 صراحتاً Proposed هستند با برچسب خنثی «پیشنهادی/در انتظار تعیین‌تکلیف» یا متن غیرقطعی مشخص شوند؛ آن‌ها را به‌عنوان وضعیت قطعی محصول رنگ‌آمیزی نکنید.
- اقدام نهایی هر مرحله در نوار پایین ثابت و جدا از ناوبری باشد؛ فقط مرحله‌ای که سند اجازه می‌دهد فعال باشد. شکست ذخیره/اعزام/دریافت نباید موفقیت بصری یا تغییر موجودی خوش‌بینانه نشان دهد.

### ۷.۳ حالت‌ها و پاسخ‌گویی

- مقصد/مبدأ نامعتبر، انبار غیرفعال، کالای غیرانبارپذیر، تنوع انتخاب‌نشده، مقدار نامعتبر، موجودی ناکافی، داده قدیمی، حالت آفلاین و خطای نهایی‌سازی با پیام مستقل نمایش داده شوند.
- فهرست‌های طولانی از ردیف‌های کم‌ارتفاع و Divider استفاده کنند؛ هویت کالا و مقدار/واحد در عرض 320dp روی هم قرار گیرند و حذف نشوند.
- کد سند، بارکد و شناسه‌ها LTR؛ تاریخ سند شمسی؛ مبلغ/مقدار با تنظیم رقم و واحد فروشگاه نمایش داده شود.
- Light/Dark/System از توکن‌های D-146 پیروی می‌کنند. وضعیت‌ها همیشه برچسب و آیکون دارند؛ از blur، گرادیان سنگین و سایه چندلایه استفاده نشود.
- وضعیت این تکمیل Draft است. موارد §5.5، به‌ویژه مدل جزئی دریافت، reason codeهای موجودی اولیه، نمایش دفترکل انتقال و شناسه‌های مجوز/idempotency، باز می‌مانند.


### WAC trigger — D-168 (2026-12-25)

- Receipt finalization requires a finalized purchase invoice and outstanding eligible invoice quantities. A receipt cannot be finalized against a draft/unfinalized purchase invoice.
- Purchase invoice finalization records financial effects only; it does not post stock or update WAC.
- Each finalized partial receipt posts only its actual received quantity and updates store-wide WAC using the landed unit cost from the finalized invoice and approved cost allocations.
- Goods that arrive before the supplier invoice is finalized cannot be finalized into saleable stock in Stage 1. This avoids provisional or uncosted stock.
- Late eligible landed costs use controlled adjustments under D-015/D-105; do not rewrite sale-line cost snapshots. Closed-period adjustments follow D-115.
