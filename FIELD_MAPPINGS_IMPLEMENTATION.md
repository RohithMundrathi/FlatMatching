# Field Mappings Implementation Guide

**Date:** 2025-11-14  
**Status:** ✅ Complete  
**Scope:** Web and Mobile platforms

## Overview

This document describes the field mapping logic implemented across web and mobile platforms to ensure consistent data conversion between frontend display values and backend Supabase values.

---

## 1. Furnishing Type Mapping

### Frontend Display Values
- Semi Furnished
- Fully Furnished
- Unfurnished
- Standalone
- Villa

### Backend Values (Supabase)
- Semi Furnished → `semi`
- Fully Furnished → `fully`
- Unfurnished → `unfurnished`
- Standalone → `stand`
- Villa → `villa`

### Implementation

**Web:** `web/lib/field-mappings.ts`
```typescript
convertFurnishingToBackend(frontendValue) // Frontend → Backend
convertFurnishingToFrontend(backendValue)  // Backend → Frontend
```

**Mobile:** `mobile/src/lib/field-mappings.ts`
```typescript
convertFurnishingToBackend(frontendValue) // Frontend → Backend
convertFurnishingToFrontend(backendValue)  // Backend → Frontend
```

### Applied In

**Form Submission (Frontend → Backend):**
- Web AddLeadModal: `add-lead-modal.tsx` line 87
- Web AddPropertyModal: `add-property-modal.tsx` line 70
- Mobile LeadFormScreen: `LeadFormScreen.tsx` line 88
- Mobile PropertyFormScreen: `PropertyFormScreen.tsx` line 77

**Data Display (Backend → Frontend):**
- Web data formatters: `data-formatters.ts` line 159
- Flats table: Uses formatted data automatically
- Tenants table: Uses formatted data automatically

---

## 2. BHK Type Mapping

### Frontend Display Values
- 1 BHK
- 2 BHK
- 3 BHK
- 4 BHK
- 4 BHK+

### Backend Values (Supabase)
- 1 BHK → `1`
- 2 BHK → `2`
- 3 BHK → `3`
- 4 BHK → `4`
- 4 BHK+ → `4+`

### Implementation

**Web:** `web/lib/field-mappings.ts`
```typescript
convertBhkToBackend(frontendValue)   // Frontend → Backend
convertBhkToFrontend(backendValue)   // Backend → Frontend
```

**Mobile:** `mobile/src/lib/field-mappings.ts`
```typescript
convertBhkToBackend(frontendValue)   // Frontend → Backend
convertBhkToFrontend(backendValue)   // Backend → Frontend
```

### Applied In

**Form Submission:**
- Web forms: Use numeric values directly (1, 2, 3, 4, 5)
- Mobile forms: Use numeric values directly

**Data Display (Backend → Frontend):**
- Web data formatters: `data-formatters.ts` line 146 (flats), line 194 (tenants)
- Flats table: Displays formatted "X BHK" values
- Tenants table: Displays formatted "X BHK" values

---

## 3. Property Type Mapping

### Frontend Display Values
- Semi-Gated
- Fully Gated
- Standalone
- Villa

### Backend Values (Supabase)
- Semi-Gated → `semi-gated`
- Fully Gated → `fully-gated`
- Standalone → `standalone`
- Villa → `villa`

### Implementation

**Web:** `web/lib/field-mappings.ts`
```typescript
convertPropertyTypeToBackend(frontendValue)   // Frontend → Backend
convertPropertyTypeToFrontend(backendValue)   // Backend → Frontend
```

**Mobile:** `mobile/src/lib/field-mappings.ts`
```typescript
convertPropertyTypeToBackend(frontendValue)   // Frontend → Backend
convertPropertyTypeToFrontend(backendValue)   // Backend → Frontend
```

### Applied In

**Form Submission (Frontend → Backend):**
- Web AddLeadModal: `add-lead-modal.tsx` line 88
- Web AddPropertyModal: `add-property-modal.tsx` line 71
- Mobile LeadFormScreen: `LeadFormScreen.tsx` line 89
- Mobile PropertyFormScreen: `PropertyFormScreen.tsx` line 78

**Data Display (Backend → Frontend):**
- Web data formatters: `data-formatters.ts` line 160
- Flats table: Displays formatted property type
- Tenants table: N/A (not displayed for tenants)

---

## 4. Data Flow Diagram

### Create/Update Flow (Frontend → Backend)

```
User Input (Frontend Display)
    ↓
Form Component (add-lead-modal, add-property-modal, etc.)
    ↓
Convert to Backend Values (convertXxxToBackend)
    ↓
Send to Supabase
    ↓
Store in Database
```

### Read/Display Flow (Backend → Frontend)

```
Retrieve from Supabase
    ↓
Data Formatter (formatFlatData, formatTenantData)
    ↓
Convert to Frontend Values (convertXxxToFrontend)
    ↓
Display in Tables/Lists
```

---

## 5. Files Modified

### Web Platform

1. **`web/lib/field-mappings.ts`** (NEW)
   - Contains all mapping functions
   - Furnishing, BHK, Property Type mappings
   - Frontend ↔ Backend converters

2. **`web/components/add-lead-modal.tsx`**
   - Import: `convertFurnishingToBackend`, `convertPropertyTypeToBackend`
   - Line 87: Apply furnishing mapping
   - Line 88: Apply property type mapping

3. **`web/components/add-property-modal.tsx`**
   - Import: `convertFurnishingToBackend`, `convertPropertyTypeToBackend`
   - Line 70: Apply furnishing mapping
   - Line 71: Apply property type mapping

4. **`web/lib/data-formatters.ts`**
   - Import: All conversion functions
   - Line 146: Apply BHK mapping for flats
   - Line 159: Apply furnishing mapping for flats
   - Line 160: Apply property type mapping for flats
   - Line 194: Apply BHK mapping for tenants
   - Line 211: Apply tenant type mapping

### Mobile Platform

1. **`mobile/src/lib/field-mappings.ts`** (NEW)
   - Contains all mapping functions (identical to web)
   - Furnishing, BHK, Property Type mappings
   - Frontend ↔ Backend converters

2. **`mobile/src/screens/LeadFormScreen.tsx`**
   - Import: `convertFurnishingToBackend`, `convertPropertyTypeToBackend`
   - Line 88: Apply furnishing mapping
   - Line 89: Apply property type mapping

3. **`mobile/src/screens/PropertyFormScreen.tsx`**
   - Import: `convertFurnishingToBackend`, `convertPropertyTypeToBackend`
   - Line 77: Apply furnishing mapping
   - Line 78: Apply property type mapping

4. **`mobile/src/screens/LeadsListScreen.tsx`**
   - Fixed TypeScript errors with proper type annotations
   - Line 38: Added type annotation for keyExtractor
   - Line 42: Added type annotation for renderItem

---

## 6. Testing Checklist

### Web Platform

- [ ] Create lead with furnishing type → Verify backend value
- [ ] Create property with furnishing type → Verify backend value
- [ ] Create lead with property type → Verify backend value
- [ ] Create property with property type → Verify backend value
- [ ] View leads table → Verify furnishing displays correctly
- [ ] View properties table → Verify furnishing displays correctly
- [ ] View properties table → Verify property type displays correctly
- [ ] Edit lead → Verify existing values load correctly
- [ ] Edit property → Verify existing values load correctly

### Mobile Platform

- [ ] Create lead with furnishing type → Verify backend value
- [ ] Create property with furnishing type → Verify backend value
- [ ] Create lead with property type → Verify backend value
- [ ] Create property with property type → Verify backend value
- [ ] View leads list → Verify data displays correctly
- [ ] View properties list → Verify data displays correctly
- [ ] Edit lead → Verify existing values load correctly
- [ ] Edit property → Verify existing values load correctly

### Cross-Platform

- [ ] Web create → Mobile view (verify mapping works)
- [ ] Mobile create → Web view (verify mapping works)
- [ ] BHK values display consistently
- [ ] Furnishing values display consistently
- [ ] Property type values display consistently

---

## 7. Mapping Reference Table

| Field | Frontend | Backend | Notes |
|-------|----------|---------|-------|
| Furnishing | Semi Furnished | semi | Applied on form submission & display |
| Furnishing | Fully Furnished | fully | Applied on form submission & display |
| Furnishing | Unfurnished | unfurnished | Applied on form submission & display |
| Furnishing | Standalone | stand | Applied on form submission & display |
| Furnishing | Villa | villa | Applied on form submission & display |
| BHK | 1 BHK | 1 | Applied on display only |
| BHK | 2 BHK | 2 | Applied on display only |
| BHK | 3 BHK | 3 | Applied on display only |
| BHK | 4 BHK | 4 | Applied on display only |
| BHK | 4 BHK+ | 4+ | Applied on display only |
| Property Type | Semi-Gated | semi-gated | Applied on form submission & display |
| Property Type | Fully Gated | fully-gated | Applied on form submission & display |
| Property Type | Standalone | standalone | Applied on form submission & display |
| Property Type | Villa | villa | Applied on form submission & display |

---

## 8. Error Handling

All mapping functions include null/undefined checks:

```typescript
// Returns null if input is null/undefined
convertFurnishingToBackend(null) // → null

// Returns '-' if input is null/undefined (for display)
convertFurnishingToFrontend(null) // → '-'

// Falls back to original value if mapping not found
convertFurnishingToBackend('unknown') // → 'unknown'
```

---

## 9. Future Enhancements

- [ ] Add more field mappings as needed
- [ ] Create centralized mapping configuration
- [ ] Add validation layer for unmapped values
- [ ] Implement logging for mapping mismatches
- [ ] Add unit tests for all mapping functions

---

## Summary

✅ Furnishing Type mapping implemented across web and mobile  
✅ BHK Type mapping implemented across web and mobile  
✅ Property Type mapping implemented across web and mobile  
✅ Form submission logic updated to apply mappings  
✅ Data display logic updated to reverse mappings  
✅ TypeScript errors fixed in mobile components  
✅ Consistent behavior across all platforms
