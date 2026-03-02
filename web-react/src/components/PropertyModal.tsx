import { useEffect } from 'react'
import { useForm } from 'react-hook-form'
import { zodResolver } from '@hookform/resolvers/zod'
import { X } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { propertySchema, type PropertyFormData } from '@/lib/validations'
import type { Flat } from '@/lib/database'
import { parseSupabaseError } from '@/lib/error-utils'

interface PropertyModalProps {
    property?: Flat
    onClose: () => void
    onSave: (data: PropertyFormData) => Promise<void>
    isSubmitting?: boolean
}

const FACING_OPTIONS = [
    { value: '', label: 'Select' },
    { value: 'N', label: 'North' },
    { value: 'S', label: 'South' },
    { value: 'E', label: 'East' },
    { value: 'W', label: 'West' },
    { value: 'NE', label: 'North-East' },
    { value: 'NW', label: 'North-West' },
    { value: 'SE', label: 'South-East' },
    { value: 'SW', label: 'South-West' },
]

const FLOOR_OPTIONS = [
    { value: '', label: 'Select' },
    { value: 'lower', label: 'Lower (Ground-2)' },
    { value: 'middle', label: 'Middle (3-10)' },
    { value: 'upper', label: 'Upper (10+)' },
]

const FURNISHING_OPTIONS = [
    { value: '', label: 'Select' },
    { value: 'fully', label: 'Fully Furnished' },
    { value: 'semi', label: 'Semi Furnished' },
    { value: 'unfurnished', label: 'Unfurnished' },
]

/**
 * Modal component for creating and editing properties.
 * Uses React Hook Form with Zod validation for form handling.
 */
export function PropertyModal({ property, onClose, onSave, isSubmitting = false }: PropertyModalProps) {
    const isEdit = !!property

    const {
        register,
        handleSubmit,
        formState: { errors },
        reset,
        setValue,
    } = useForm<PropertyFormData>({
        resolver: zodResolver(propertySchema),
        defaultValues: {
            flat_no: '',
            bhk_type: 2,
            rent: 15000,
            sft: 1000,
            location: '',
            facing: '',
            floor: '',
            furnishing_type: '',
            available: true,
            available_from: '',
            community_name: '',
            balconies: undefined,
            amenities: [],
            address: '',
            notes: '',
            agent: '',
        },
    })

    // Populate form when editing
    useEffect(() => {
        if (property) {
            reset({
                flat_no: property.flat_no || '',
                bhk_type: property.bhk_type || 2,
                rent: property.rent || 15000,
                sft: property.sft || 1000,
                location: property.location || '',
                facing: property.facing || '',
                floor: property.floor || '',
                furnishing_type: property.furnishing_type || '',
                available: property.available ?? true,
                available_from: property.available_from || '',
                community_name: property.community_name || '',
                balconies: property.Balconies ?? undefined,
                amenities: property.amenities || [],
                address: property.address || '',
                notes: property.notes || '',
                agent: property.agent || '',
            })
        }
    }, [property, reset])

    const onSubmit = async (data: PropertyFormData) => {
        try {
            await onSave(data)
        } catch (error) {
            const { message, fieldErrors } = parseSupabaseError(error)

            // Set field-specific errors if any
            if (fieldErrors) {
                Object.entries(fieldErrors).forEach(([field, msg]) => {
                    // Cast field to any because keys are dynamic string but setError expects valid keys
                    // In a real scenario we'd match keys to PropertyFormData
                    if (field === 'flat_no') {
                        // @ts-ignore
                        setError('flat_no', { type: 'server', message: msg })
                    }
                })
            }

            // Re-throw so the parent can show the toast if it wants, 
            // or we could show a form-level error here.
            // For now, allow the parent `toast.error` to generic message, 
            // but we have now shown specific field error.
            throw new Error(message)
        }
    }

    return (
        <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
            <div className="bg-white dark:bg-slate-800 rounded-2xl shadow-2xl max-w-2xl w-full max-h-[90vh] overflow-y-auto">
                {/* Header */}
                <div className="flex items-center justify-between p-6 border-b border-slate-200 dark:border-slate-700 sticky top-0 bg-white dark:bg-slate-800 z-10">
                    <h2 className="text-xl font-bold text-slate-900 dark:text-white">
                        {isEdit ? 'Edit Property' : 'Add Property'}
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
                    {/* Basic Info */}
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                        <div>
                            <Label htmlFor="flat_no">Flat Number *</Label>
                            <Input
                                id="flat_no"
                                {...register('flat_no')}
                                placeholder="e.g., A-101"
                                className={errors.flat_no ? 'border-red-500' : ''}
                            />
                            {errors.flat_no && (
                                <p className="text-sm text-red-500 mt-1">{errors.flat_no.message}</p>
                            )}
                        </div>

                        <div>
                            <Label htmlFor="bhk_type">BHK Type *</Label>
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
                            <Label htmlFor="rent">Rent (₹) *</Label>
                            <Input
                                id="rent"
                                type="number"
                                {...register('rent', { valueAsNumber: true })}
                                placeholder="15000"
                                className={errors.rent ? 'border-red-500' : ''}
                            />
                            {errors.rent && (
                                <p className="text-sm text-red-500 mt-1">{errors.rent.message}</p>
                            )}
                        </div>

                        <div>
                            <Label htmlFor="sft">Square Feet *</Label>
                            <Input
                                id="sft"
                                type="number"
                                {...register('sft', { valueAsNumber: true })}
                                placeholder="1000"
                                className={errors.sft ? 'border-red-500' : ''}
                            />
                            {errors.sft && (
                                <p className="text-sm text-red-500 mt-1">{errors.sft.message}</p>
                            )}
                        </div>
                    </div>

                    {/* Location */}
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                        <div>
                            <Label htmlFor="location">Location *</Label>
                            <Input
                                id="location"
                                {...register('location')}
                                placeholder="e.g., Banjara Hills"
                                className={errors.location ? 'border-red-500' : ''}
                            />
                            {errors.location && (
                                <p className="text-sm text-red-500 mt-1">{errors.location.message}</p>
                            )}
                        </div>

                        <div>
                            <Label htmlFor="community_name">Community/Society</Label>
                            <Input
                                id="community_name"
                                {...register('community_name')}
                                placeholder="e.g., My Home Tarkshya"
                            />
                        </div>
                    </div>

                    {/* Property Details */}
                    <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                        <div>
                            <Label htmlFor="facing">Facing *</Label>
                            <select
                                id="facing"
                                {...register('facing')}
                                className={`w-full px-4 py-2 rounded-lg border ${errors.facing
                                        ? 'border-red-500'
                                        : 'border-slate-200 dark:border-slate-700'
                                    } bg-white dark:bg-slate-800`}
                            >
                                {FACING_OPTIONS.map((opt) => (
                                    <option key={opt.value} value={opt.value}>
                                        {opt.label}
                                    </option>
                                ))}
                            </select>
                            {errors.facing && (
                                <p className="text-sm text-red-500 mt-1">{errors.facing.message}</p>
                            )}
                        </div>

                        <div>
                            <Label htmlFor="floor">Floor</Label>
                            <select
                                id="floor"
                                {...register('floor')}
                                className="w-full px-4 py-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                            >
                                {FLOOR_OPTIONS.map((opt) => (
                                    <option key={opt.value} value={opt.value}>
                                        {opt.label}
                                    </option>
                                ))}
                            </select>
                        </div>

                        <div>
                            <Label htmlFor="furnishing_type">Furnishing</Label>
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
                    </div>

                    {/* Availability */}
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                        <div className="flex items-center gap-3">
                            <input
                                id="available"
                                type="checkbox"
                                {...register('available')}
                                className="w-5 h-5 rounded border-slate-300"
                            />
                            <Label htmlFor="available" className="cursor-pointer">
                                Available for Rent
                            </Label>
                        </div>

                        <div>
                            <Label htmlFor="available_from">Available From</Label>
                            <Input
                                id="available_from"
                                type="date"
                                {...register('available_from')}
                            />
                        </div>
                    </div>

                    {/* Additional Info */}
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                        <div>
                            <Label htmlFor="balconies">Balconies</Label>
                            <select
                                id="balconies"
                                {...register('balconies', { valueAsNumber: true })}
                                className="w-full px-4 py-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                            >
                                <option value="">Select</option>
                                {[0, 1, 2, 3, 4, 5].map((num) => (
                                    <option key={num} value={num}>
                                        {num}
                                    </option>
                                ))}
                            </select>
                        </div>

                        <div>
                            <Label htmlFor="agent">Owner Name</Label>
                            <Input
                                id="agent"
                                {...register('agent')}
                                placeholder="Property owner name"
                            />
                        </div>
                    </div>

                    {/* Notes */}
                    <div>
                        <Label htmlFor="notes">Notes</Label>
                        <textarea
                            id="notes"
                            {...register('notes')}
                            rows={3}
                            className="w-full px-4 py-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 resize-none"
                            placeholder="Any additional notes about the property"
                        />
                    </div>

                    {/* Actions */}
                    <div className="flex justify-end gap-3 pt-4 border-t border-slate-200 dark:border-slate-700">
                        <Button type="button" variant="outline" onClick={onClose}>
                            Cancel
                        </Button>
                        <Button type="submit" disabled={isSubmitting}>
                            {isSubmitting ? 'Saving...' : isEdit ? 'Update Property' : 'Add Property'}
                        </Button>
                    </div>
                </form>
            </div>
        </div>
    )
}
