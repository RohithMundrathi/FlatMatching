import { useEffect } from 'react'
import { useForm } from 'react-hook-form'
import { zodResolver } from '@hookform/resolvers/zod'
import { X } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { tenantSchema, type TenantFormData } from '@/lib/validations'
import type { Tenant } from '@/lib/database'

interface LeadModalProps {
    lead?: Tenant
    onClose: () => void
    onSave: (data: TenantFormData) => Promise<void>
    isSubmitting?: boolean
}

const TENANT_TYPE_OPTIONS = [
    { value: '', label: 'Select' },
    { value: 'family', label: 'Family' },
    { value: 'bachelors', label: 'Bachelors' },
    { value: 'working_professionals', label: 'Working Professionals' },
    { value: 'students', label: 'Students' },
]

const FURNISHING_OPTIONS = [
    { value: '', label: 'Any' },
    { value: 'fully', label: 'Fully Furnished' },
    { value: 'semi', label: 'Semi Furnished' },
    { value: 'unfurnished', label: 'Unfurnished' },
]

const FLOOR_OPTIONS = [
    { value: '', label: 'Any' },
    { value: 'lower', label: 'Lower (Ground-2)' },
    { value: 'middle', label: 'Middle (3-10)' },
    { value: 'upper', label: 'Upper (10+)' },
]

const STATUS_OPTIONS = [
    { value: 'active', label: 'Active' },
    { value: 'new', label: 'New' },
    { value: 'contacted', label: 'Contacted' },
    { value: 'converted', label: 'Converted' },
    { value: 'inactive', label: 'Inactive' },
]

/**
 * Modal component for creating and editing leads/tenants.
 * Uses React Hook Form with Zod validation for form handling.
 */
export function LeadModal({ lead, onClose, onSave, isSubmitting = false }: LeadModalProps) {
    const isEdit = !!lead

    const {
        register,
        handleSubmit,
        formState: { errors },
        reset,
    } = useForm<TenantFormData>({
        resolver: zodResolver(tenantSchema),
        defaultValues: {
            name: '',
            phone: '',
            email: '',
            bhk_type: 2,
            budget_min: 10000,
            budget_max: 25000,
            sft_min: 0,
            preferred_locations: [],
            move_in_date: '',
            occupation: '',
            family_size: undefined,
            pet_friendly: false,
            tenant_type: '',
            furnishing_type: '',
            preferred_floor: '',
            notes: '',
            status: 'active',
        },
    })

    // Populate form when editing
    useEffect(() => {
        if (lead) {
            reset({
                name: lead.name || '',
                phone: lead.phone || '',
                email: lead.email || '',
                bhk_type: lead.bhk_type || 2,
                budget_min: lead.budget_min || 10000,
                budget_max: lead.budget_max || 25000,
                sft_min: lead.sft_min || 0,
                preferred_locations: lead.preferred_locations || [],
                move_in_date: lead.move_in_date || '',
                occupation: lead.occupation || '',
                family_size: lead.family_size ?? undefined,
                pet_friendly: lead.pet_friendly || false,
                tenant_type: lead.tenant_type || '',
                furnishing_type: lead.furnishing_type || '',
                preferred_floor: lead.preferred_floor || '',
                notes: lead.notes || '',
                status: (lead.status || 'active') as TenantFormData['status'],
            })
        }
    }, [lead, reset])

    const onSubmit = async (data: TenantFormData) => {
        // Clean up phone number
        if (data.phone) {
            data.phone = data.phone.replace(/[\s-]/g, '')
        }
        await onSave(data)
    }

    return (
        <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
            <div className="bg-white dark:bg-slate-800 rounded-2xl shadow-2xl max-w-2xl w-full max-h-[90vh] overflow-y-auto">
                {/* Header */}
                <div className="flex items-center justify-between p-6 border-b border-slate-200 dark:border-slate-700 sticky top-0 bg-white dark:bg-slate-800 z-10">
                    <h2 className="text-xl font-bold text-slate-900 dark:text-white">
                        {isEdit ? 'Edit Lead' : 'Add Lead'}
                    </h2>
                    <button
                        onClick={onClose}
                        className="p-2 hover:bg-slate-100 dark:hover:bg-slate-700 rounded-lg transition-colors"
                        aria-label="Close modal"
                    >
                        <X className="w-5 h-5" />
                    </button>
                </div>

                {/* Form */}
                <form onSubmit={handleSubmit(onSubmit)} className="p-6 space-y-6">
                    {/* Contact Info */}
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                        <div>
                            <Label htmlFor="name">Name *</Label>
                            <Input
                                id="name"
                                {...register('name')}
                                placeholder="Tenant name"
                                className={errors.name ? 'border-red-500' : ''}
                            />
                            {errors.name && (
                                <p className="text-sm text-red-500 mt-1">{errors.name.message}</p>
                            )}
                        </div>

                        <div>
                            <Label htmlFor="phone">Phone</Label>
                            <Input
                                id="phone"
                                {...register('phone')}
                                placeholder="+91 98765 43210"
                                className={errors.phone ? 'border-red-500' : ''}
                            />
                            {errors.phone && (
                                <p className="text-sm text-red-500 mt-1">{errors.phone.message}</p>
                            )}
                        </div>

                        <div>
                            <Label htmlFor="email">Email</Label>
                            <Input
                                id="email"
                                type="email"
                                {...register('email')}
                                placeholder="email@example.com"
                                className={errors.email ? 'border-red-500' : ''}
                            />
                            {errors.email && (
                                <p className="text-sm text-red-500 mt-1">{errors.email.message}</p>
                            )}
                        </div>

                        <div>
                            <Label htmlFor="occupation">Occupation</Label>
                            <Input
                                id="occupation"
                                {...register('occupation')}
                                placeholder="e.g., Software Engineer"
                            />
                        </div>
                    </div>

                    {/* Preferences */}
                    <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                        <div>
                            <Label htmlFor="bhk_type">BHK Preference *</Label>
                            <select
                                id="bhk_type"
                                {...register('bhk_type', { valueAsNumber: true })}
                                className="w-full px-4 py-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                            >
                                {[1, 2, 3, 4, 5].map((bhk) => (
                                    <option key={bhk} value={bhk}>
                                        {bhk} BHK
                                    </option>
                                ))}
                            </select>
                            {errors.bhk_type && (
                                <p className="text-sm text-red-500 mt-1">{errors.bhk_type.message}</p>
                            )}
                        </div>

                        <div>
                            <Label htmlFor="budget_min">Min Budget (₹) *</Label>
                            <Input
                                id="budget_min"
                                type="number"
                                {...register('budget_min', { valueAsNumber: true })}
                                placeholder="10000"
                                className={errors.budget_min ? 'border-red-500' : ''}
                            />
                            {errors.budget_min && (
                                <p className="text-sm text-red-500 mt-1">{errors.budget_min.message}</p>
                            )}
                        </div>

                        <div>
                            <Label htmlFor="budget_max">Max Budget (₹) *</Label>
                            <Input
                                id="budget_max"
                                type="number"
                                {...register('budget_max', { valueAsNumber: true })}
                                placeholder="25000"
                                className={errors.budget_max ? 'border-red-500' : ''}
                            />
                            {errors.budget_max && (
                                <p className="text-sm text-red-500 mt-1">{errors.budget_max.message}</p>
                            )}
                        </div>
                    </div>

                    {/* Additional Preferences */}
                    <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                        <div>
                            <Label htmlFor="tenant_type">Tenant Type</Label>
                            <select
                                id="tenant_type"
                                {...register('tenant_type')}
                                className="w-full px-4 py-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                            >
                                {TENANT_TYPE_OPTIONS.map((opt) => (
                                    <option key={opt.value} value={opt.value}>
                                        {opt.label}
                                    </option>
                                ))}
                            </select>
                        </div>

                        <div>
                            <Label htmlFor="furnishing_type">Furnishing Preference</Label>
                            <select
                                id="furnishing_type"
                                {...register('furnishing_type')}
                                className="w-full px-4 py-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                            >
                                {FURNISHING_OPTIONS.map((opt) => (
                                    <option key={opt.value} value={opt.value}>
                                        {opt.label}
                                    </option>
                                ))}
                            </select>
                        </div>

                        <div>
                            <Label htmlFor="preferred_floor">Floor Preference</Label>
                            <select
                                id="preferred_floor"
                                {...register('preferred_floor')}
                                className="w-full px-4 py-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                            >
                                {FLOOR_OPTIONS.map((opt) => (
                                    <option key={opt.value} value={opt.value}>
                                        {opt.label}
                                    </option>
                                ))}
                            </select>
                        </div>
                    </div>

                    {/* Family & Move-in */}
                    <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                        <div>
                            <Label htmlFor="family_size">Family Size</Label>
                            <Input
                                id="family_size"
                                type="number"
                                {...register('family_size', { valueAsNumber: true })}
                                placeholder="2"
                            />
                        </div>

                        <div>
                            <Label htmlFor="move_in_date">Move-in Date</Label>
                            <Input
                                id="move_in_date"
                                type="date"
                                {...register('move_in_date')}
                            />
                        </div>

                        <div>
                            <Label htmlFor="status">Status</Label>
                            <select
                                id="status"
                                {...register('status')}
                                className="w-full px-4 py-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                            >
                                {STATUS_OPTIONS.map((opt) => (
                                    <option key={opt.value} value={opt.value}>
                                        {opt.label}
                                    </option>
                                ))}
                            </select>
                        </div>
                    </div>

                    {/* Pet Friendly */}
                    <div className="flex items-center gap-3">
                        <input
                            id="pet_friendly"
                            type="checkbox"
                            {...register('pet_friendly')}
                            className="w-5 h-5 rounded border-slate-300"
                        />
                        <Label htmlFor="pet_friendly" className="cursor-pointer">
                            Needs pet-friendly property
                        </Label>
                    </div>

                    {/* Notes */}
                    <div>
                        <Label htmlFor="notes">Notes</Label>
                        <textarea
                            id="notes"
                            {...register('notes')}
                            rows={3}
                            className="w-full px-4 py-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 resize-none"
                            placeholder="Any additional notes about the tenant"
                        />
                    </div>

                    {/* Actions */}
                    <div className="flex justify-end gap-3 pt-4 border-t border-slate-200 dark:border-slate-700">
                        <Button type="button" variant="outline" onClick={onClose}>
                            Cancel
                        </Button>
                        <Button type="submit" disabled={isSubmitting}>
                            {isSubmitting ? 'Saving...' : isEdit ? 'Update Lead' : 'Add Lead'}
                        </Button>
                    </div>
                </form>
            </div>
        </div>
    )
}
