import { describe, it, expect } from 'vitest'
import { z } from 'zod'
import {
    propertySchema,
    tenantSchema,
    loginSchema,
    forgotPasswordSchema,
} from '../validations'

describe('propertySchema', () => {
    it('validates valid property data', () => {
        const validData = {
            flat_no: 'A-101',
            bhk_type: 2,
            rent: 25000,
            sft: 1200,
            location: 'Banjara Hills',
            available: true,
        }

        const result = propertySchema.safeParse(validData)
        expect(result.success).toBe(true)
    })

    it('rejects empty flat_no', () => {
        const invalidData = {
            flat_no: '',
            bhk_type: 2,
            rent: 25000,
            sft: 1200,
            location: 'Banjara Hills',
        }

        const result = propertySchema.safeParse(invalidData)
        expect(result.success).toBe(false)
    })

    it('rejects bhk_type outside range', () => {
        const invalidData = {
            flat_no: 'A-101',
            bhk_type: 6, // Invalid: must be 1-5
            rent: 25000,
            sft: 1200,
            location: 'Banjara Hills',
        }

        const result = propertySchema.safeParse(invalidData)
        expect(result.success).toBe(false)
    })

    it('rejects negative rent', () => {
        const invalidData = {
            flat_no: 'A-101',
            bhk_type: 2,
            rent: -100,
            sft: 1200,
            location: 'Banjara Hills',
        }

        const result = propertySchema.safeParse(invalidData)
        expect(result.success).toBe(false)
    })

    it('allows optional fields to be null', () => {
        const validData = {
            flat_no: 'A-101',
            bhk_type: 2,
            rent: 25000,
            sft: 1200,
            location: 'Banjara Hills',
            facing: null,
            floor: null,
            furnishing_type: null,
        }

        const result = propertySchema.safeParse(validData)
        expect(result.success).toBe(true)
    })
})

describe('tenantSchema', () => {
    it('validates valid tenant data', () => {
        const validData = {
            name: 'John Doe',
            bhk_type: 2,
            budget_min: 15000,
            budget_max: 25000,
            sft_min: 0,
            pet_friendly: false,
            status: 'active',
        }

        const result = tenantSchema.safeParse(validData)
        expect(result.success).toBe(true)
    })

    it('rejects name less than 2 characters', () => {
        const invalidData = {
            name: 'J',
            bhk_type: 2,
            budget_min: 15000,
            budget_max: 25000,
        }

        const result = tenantSchema.safeParse(invalidData)
        expect(result.success).toBe(false)
    })

    it('rejects budget_max less than budget_min', () => {
        const invalidData = {
            name: 'John Doe',
            bhk_type: 2,
            budget_min: 25000,
            budget_max: 15000, // Less than min
        }

        const result = tenantSchema.safeParse(invalidData)
        expect(result.success).toBe(false)
    })

    it('validates phone number format', () => {
        const validData = {
            name: 'John Doe',
            phone: '+919876543210',
            bhk_type: 2,
            budget_min: 15000,
            budget_max: 25000,
        }

        const result = tenantSchema.safeParse(validData)
        expect(result.success).toBe(true)
    })

    it('rejects invalid phone number', () => {
        const invalidData = {
            name: 'John Doe',
            phone: '123', // Too short
            bhk_type: 2,
            budget_min: 15000,
            budget_max: 25000,
        }

        const result = tenantSchema.safeParse(invalidData)
        expect(result.success).toBe(false)
    })
})

describe('loginSchema', () => {
    it('validates valid login data', () => {
        const validData = {
            email: 'test@example.com',
            password: 'password123',
        }

        const result = loginSchema.safeParse(validData)
        expect(result.success).toBe(true)
    })

    it('rejects invalid email', () => {
        const invalidData = {
            email: 'not-an-email',
            password: 'password123',
        }

        const result = loginSchema.safeParse(invalidData)
        expect(result.success).toBe(false)
    })

    it('rejects short password', () => {
        const invalidData = {
            email: 'test@example.com',
            password: '12345', // Less than 6 characters
        }

        const result = loginSchema.safeParse(invalidData)
        expect(result.success).toBe(false)
    })
})

describe('forgotPasswordSchema', () => {
    it('validates valid email', () => {
        const validData = {
            email: 'test@example.com',
        }

        const result = forgotPasswordSchema.safeParse(validData)
        expect(result.success).toBe(true)
    })

    it('rejects empty email', () => {
        const invalidData = {
            email: '',
        }

        const result = forgotPasswordSchema.safeParse(invalidData)
        expect(result.success).toBe(false)
    })
})
