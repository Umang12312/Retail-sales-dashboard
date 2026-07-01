# Power BI Data Model — Star Schema Design

## 1. Why a Star Schema

A star schema (one fact table surrounded by conformed dimension tables) is used instead of a single
flat table because it:

- Keeps the model size small (dimension attributes like `CustomerName`, `ProductName` are stored once,
  not repeated on every transaction row)
- Lets DAX filter propagation work correctly and predictably (single-direction relationships)
- Matches what the SQL layer already produces (`fact_orders`, `dim_customers`, `dim_products`,
  `dim_regions`, `dim_calendar`) — no rework needed between the database and the BI layer
- Is the schema every BI hiring manager expects to see in a portfolio project

## 2. Tables in the Model

| Table | Type | Grain / Purpose |
|---|---|---|
| `fact_orders` | Fact | One row per product line item per order (lowest grain available) |
| `dim_customers` | Dimension | One row per customer |
| `dim_products` | Dimension | One row per product |
| `dim_regions` | Dimension | One row per Region/State/City combination |
| `dim_calendar` | Dimension | One row per calendar date, 2021-01-01 to 2025-12-31 |
| `_Measures` | Disconnected | Empty table that holds all DAX measures for a clean Fields list |

## 3. Relationships

```
dim_calendar[DateKey]  1 ──── * fact_orders[OrderDateKey]   (active)
dim_calendar[DateKey]  1 ──── * fact_orders[ShipDateKey]    (inactive — activate via USERELATIONSHIP
                                                               when building ship-date-based measures)
dim_customers[CustomerKey] 1 ──── * fact_orders[CustomerKey]  (active)
dim_products[ProductKey]   1 ──── * fact_orders[ProductKey]   (active)
dim_regions[RegionKey]     1 ──── * fact_orders[RegionKey]    (active)
```

All relationships are **one-to-many**, filtering **single direction** (dimension → fact). This is the
recommended default in Power BI: it avoids ambiguous filter paths and keeps performance predictable.

`dim_calendar` has *two* possible relationships to `fact_orders` (OrderDate and ShipDate), but only one
can be active at a time. The OrderDate relationship is kept active since most visuals filter "when did
the sale happen", while ShipDate is used in specific shipping-performance measures via
`USERELATIONSHIP()`.

## 4. Mark as Date Table

`dim_calendar` is marked as the official Date Table (Modeling ribbon → Mark as Date Table → key column
`FullDate`). This is required for `TOTALYTD`, `SAMEPERIODLASTYEAR`, `DATEADD`, and similar time
intelligence functions to behave correctly.

## 5. Star Schema Diagram (text)

```
                         ┌──────────────────┐
                         │   dim_calendar    │
                         │-------------------│
                         │ DateKey (PK)      │
                         │ FullDate          │
                         │ Year / Month / Qtr│
                         └─────────┬─────────┘
                                   │
        ┌──────────────────┐      │      ┌───────────────────┐
        │  dim_customers    │      │      │   dim_products     │
        │-------------------│      │      │--------------------│
        │ CustomerKey (PK)  │◄─────┼─────►│ ProductKey (PK)     │
        │ CustomerName      │      │      │ ProductName         │
        │ Segment           │      ▼      │ Category/SubCategory│
        └─────────┬─────────┘ ┌──────────┐└──────────┬──────────┘
                  │           │fact_orders│           │
                  └──────────►│-----------│◄──────────┘
                              │ Sales      │
                  ┌──────────►│ Quantity   │
                  │           │ Discount   │
        ┌─────────┴─────────┐│ Profit     │
        │   dim_regions      │└───────────┘
        │--------------------│
        │ RegionKey (PK)     │
        │ Region/State/City  │
        └────────────────────┘
```

## 6. Best Practices Applied

1. **Hide foreign keys** (`CustomerKey`, `ProductKey`, `RegionKey`, `OrderDateKey` in `fact_orders`)
   from the report view — only surrogate keys used for relationships, not for slicing, stay hidden.
2. **Hide unused columns** (e.g. raw `OrderID` text if not used in visuals) to keep the Fields list
   lean for end users.
3. **Sort columns**: `dim_calendar[MonthName]` is sorted by `dim_calendar[Month]` so months display
   Jan→Dec instead of alphabetically.
4. **Data categories**: `dim_regions[City]` is set to Data Category = City, `Country` = Country, to
   enable map visuals out of the box.
5. **Integer surrogate keys** everywhere for relationships (faster joins than text keys).
6. **Single source of truth for measures**: every DAX measure lives in the `_Measures` table, not
   scattered across fact/dimension tables.
7. **Query folding preserved**: Power Query steps avoid row-by-row custom functions where a native
   M transformation (e.g. `Table.TransformColumnTypes`) would fold back to the SQL source instead.
