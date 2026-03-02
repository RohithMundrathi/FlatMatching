import { z } from 'zod'

/**
 * Centralized validation schemas using Zod.
 * These schemas are used by React Hook Form for form validation
 * and match the backend validation rules.
 */

// ============================================
// PROPERTY (FLAT) VALIDATION
// ============================================

export const propertySchema = z.object({
    flat_no: z.string().min(1, 'Flat number is required').max(50),
    bhk_type: z.number().int().min(1).max(5),
    rent: z.number().positive('Rent must be positive').max(10000000),
    sft: z.number().int().min(100).max(50000),
    location: z.string().min(1, 'Location is required').max(255),
    facing: z.string().min(1, 'Please select facing direction'),
    floor: z.string().optional(),
    furnishing_type: z.string().optional(),
    available: z.boolean(),
    available_from: z.string().optional(),
    community_name: z.string().optional(),
    balconies: z.number().int().min(0).max(10).optional(),
    amenities: z.array(z.string()).optional(),
    address: z.string().optional(),
    notes: z.string().optional(),
    agent: z.string().optional(),
})

export type PropertyFormData = z.infer<typeof propertySchema>

// ============================================
// TENANT (LEAD) VALIDATION
// ============================================

export const tenantSchema = z.object({
    name: z.string().min(2, 'Name must be at least 2 characters').max(100),
    phone: z.string().optional(),
    email: z.string().email().optional().or(z.literal('')),
    bhk_type: z.number().int().min(1).max(5),
    budget_min: z.number().positive('Budget must be positive'),
    budget_max: z.number().positive('Budget must be positive'),
    sft_min: z.number().int().min(0),
    preferred_locations: z.array(z.string()).optional(),
    move_in_date: z.string().optional(),
    occupation: z.string().optional(),
    family_size: z.number().int().positive().optional(),
    pet_friendly: z.boolean(),
    tenant_type: z.string().optional(),
    furnishing_type: z.string().optional(),
    preferred_floor: z.string().optional(),
    notes: z.string().optional(),
    status: z.enum(['active', 'new', 'contacted', 'converted', 'inactive']),
}).refine(
    (data) => data.budget_max >= data.budget_min,
    { message: 'Max budget must be >= min budget', path: ['budget_max'] }
)

export type TenantFormData = z.infer<typeof tenantSchema>

// ============================================
// LOGIN VALIDATION
// ============================================

export const loginSchema = z.object({
    email: z.string().min(1, 'Email is required').email(),
    password: z.string().min(6, 'Password must be at least 6 characters'),
})

export type LoginFormData = z.infer<typeof loginSchema>

// ============================================
// FORGOT PASSWORD VALIDATION
// ============================================

export const forgotPasswordSchema = z.object({
    email: z.string().min(1, 'Email is required').email(),
})

export type ForgotPasswordFormData = z.infer<typeof forgotPasswordSchema>

