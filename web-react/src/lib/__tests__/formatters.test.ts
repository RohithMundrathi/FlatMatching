import { describe, it, expect } from 'vitest'
import {
    formatCurrency,
    formatDate,
    formatShortDate,
    normalizePhone,
    formatPhone,
    getScoreColor,
    getScoreColorName,
    truncate,
    formatSqft,
    formatBhk,
} from '../formatters'

describe('formatCurrency', () => {
    it('formats positive numbers correctly', () => {
        expect(formatCurrency(25000)).toBe('₹25,000')
    })

    it('formats large numbers with Indian grouping', () => {
        expect(formatCurrency(1500000)).toBe('₹15,00,000')
    })

    it('handles zero', () => {
        expect(formatCurrency(0)).toBe('₹0')
    })
})

describe('formatDate', () => {
    it('formats valid date strings', () => {
        const result = formatDate('2025-01-15')
        expect(result).toContain('Jan')
        expect(result).toContain('2025')
    })

    it('returns N/A for null input', () => {
        expect(formatDate(null)).toBe('N/A')
    })

    it('returns N/A for undefined input', () => {
        expect(formatDate(undefined)).toBe('N/A')
    })
})

describe('formatShortDate', () => {
    it('formats date without year', () => {
        const result = formatShortDate('2025-01-15')
        expect(result).toContain('Jan')
        expect(result).toContain('15')
        expect(result).not.toContain('2025')
    })
})

describe('normalizePhone', () => {
    it('removes spaces and dashes', () => {
        expect(normalizePhone('+91 98765-43210')).toBe('+919876543210')
    })

    it('returns null for null input', () => {
        expect(normalizePhone(null)).toBeNull()
    })

    it('returns null for empty string', () => {
        expect(normalizePhone('')).toBeNull()
    })
})

describe('formatPhone', () => {
    it('formats 10-digit phone numbers', () => {
        expect(formatPhone('9876543210')).toBe(' 98765 43210')
    })

    it('formats phone with country code', () => {
        expect(formatPhone('+919876543210')).toBe('+91 98765 43210')
    })

    it('returns N/A for null', () => {
        expect(formatPhone(null)).toBe('N/A')
    })
})

describe('getScoreColor', () => {
    it('returns green classes for high scores', () => {
        expect(getScoreColor(85)).toContain('green')
    })

    it('returns yellow classes for medium scores', () => {
        expect(getScoreColor(70)).toContain('yellow')
    })

    it('returns red classes for low scores', () => {
        expect(getScoreColor(40)).toContain('red')
    })
})

describe('getScoreColorName', () => {
    it('returns green for scores >= 80', () => {
        expect(getScoreColorName(80)).toBe('green')
        expect(getScoreColorName(100)).toBe('green')
    })

    it('returns yellow for scores 60-79', () => {
        expect(getScoreColorName(60)).toBe('yellow')
        expect(getScoreColorName(79)).toBe('yellow')
    })

    it('returns red for scores < 60', () => {
        expect(getScoreColorName(59)).toBe('red')
        expect(getScoreColorName(0)).toBe('red')
    })
})

describe('truncate', () => {
    it('does not truncate short strings', () => {
        expect(truncate('Hello', 10)).toBe('Hello')
    })

    it('truncates long strings with ellipsis', () => {
        expect(truncate('Hello World!', 8)).toBe('Hello...')
    })
})

describe('formatSqft', () => {
    it('formats with unit', () => {
        expect(formatSqft(1200)).toBe('1,200 sft')
    })
})

describe('formatBhk', () => {
    it('formats with BHK suffix', () => {
        expect(formatBhk(2)).toBe('2 BHK')
    })
})
