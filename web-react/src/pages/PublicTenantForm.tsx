import { useState, useEffect } from 'react'
import { useParams, useNavigate } from 'react-router-dom'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { CustomSelectStandard } from '@/components/ui/custom-select'
import { Loader2, CheckCircle, AlertCircle, Users, Building2 } from 'lucide-react'
import { getFriendlyError } from '@/lib/error-utils'
import toast, { Toaster } from 'react-hot-toast'

const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL
const SUPABASE_ANON_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY

export function PublicTenantForm() {
  const { agentId } = useParams<{ agentId: string }>()
  const navigate = useNavigate()
  const [isSubmitting, setIsSubmitting] = useState(false)
  const [submitStatus, setSubmitStatus] = useState<'idle' | 'success' | 'error'>('idle')
  const [errorMessage, setErrorMessage] = useState('')
  const [agentName, setAgentName] = useState('')

  const [formData, setFormData] = useState({
    name: '',
    phone: '',
    occupation: '',
    bhk_type: 2,
    budget_min: 0,
    budget_max: 0,
    sft_min: 0,
    facing: '',
    move_in_date: '',
    pet_friendly: false,
    tenant_type: '',
    preferred_locations: '',
    furnishing_type: '',
    family_size: '',
    preferred_floor: '',
    notes: '',
  })

  // Validate agent ID on mount
  useEffect(() => {
    if (!agentId) {
      setSubmitStatus('error')
      setErrorMessage('Invalid form link. Please contact your agent for a valid link.')
    }
  }, [agentId])

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!agentId) return

    setIsSubmitting(true)
    setSubmitStatus('idle')
    setErrorMessage('')

    // Parse preferred locations from comma-separated string to array
    const locationsArray = formData.preferred_locations
      .split(',')
      .map(loc => loc.trim())
      .filter(loc => loc.length > 0)

    // Build the data to send - matching the format from LeadsPage
    const dataToSend = {
      name: formData.name,
      phone: formData.phone,
      occupation: formData.occupation,
      bhk_type: formData.bhk_type,
      budget_min: formData.budget_min,
      budget_max: formData.budget_max,
      sft_min: formData.sft_min,
      facing: formData.facing || null,
      move_in_date: formData.move_in_date || null,
      pet_friendly: formData.pet_friendly,
      tenant_type: formData.tenant_type || null,
      preferred_locations: locationsArray.length > 0 ? locationsArray : null,
      furnishing_type: formData.furnishing_type || null,
      family_size: formData.family_size ? parseInt(formData.family_size) : null,
      preferred_floor: formData.preferred_floor || null,
      notes: formData.notes || null,
      status: 'new', // New submissions start with 'new' status
    }

    try {
      const response = await fetch(`${SUPABASE_URL}/functions/v1/submit-agent-form`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'apikey': SUPABASE_ANON_KEY || '',
          'Authorization': `Bearer ${SUPABASE_ANON_KEY || ''}`,
        },
        body: JSON.stringify({
          agent_id: agentId,
          formType: 'tenant',
          formData: dataToSend,
        }),
      })

      const result = await response.json()

      if (!response.ok) {
        // If it's a structured error from our Edge Function
        if (result.details || result.message) {
          throw result // Pass the whole object which likely contains 'details' or 'message'
        }
        throw new Error(result.error || 'Submission failed')
      }

      setAgentName(result.agent_name || '')
      setSubmitStatus('success')
    } catch (error: any) {
      console.error('Submission error:', error)
      setSubmitStatus('error')
      const friendlyError = getFriendlyError(error, 'Failed to submit form. Please try again.')
      setErrorMessage(friendlyError)
      toast.error(friendlyError, {
        duration: 5000,
        position: 'top-center',
      })
    } finally {
      setIsSubmitting(false)
    }
  }

  const bhkOptions = [
    { value: '1', label: '1 BHK' },
    { value: '2', label: '2 BHK' },
    { value: '3', label: '3 BHK' },
    { value: '4', label: '4 BHK' },
    { value: '5', label: '5 BHK' },
  ]

  const tenantTypeOptions = [
    { value: '', label: 'Select Type' },
    { value: 'family', label: 'Family' },
    { value: 'bachelors', label: 'Bachelors' },
  ]

  const facingOptions = [
    { value: '', label: 'Any Direction' },
    { value: 'N', label: 'North' },
    { value: 'S', label: 'South' },
    { value: 'E', label: 'East' },
    { value: 'W', label: 'West' },
    { value: 'NE', label: 'North-East' },
    { value: 'NW', label: 'North-West' },
    { value: 'SE', label: 'South-East' },
    { value: 'SW', label: 'South-West' },
  ]

  const furnishingOptions = [
    { value: '', label: 'Any' },
    { value: 'fully', label: 'Fully Furnished' },
    { value: 'semi', label: 'Semi Furnished' },
    { value: 'unfurnished', label: 'Unfurnished' },
  ]

  const familySizeOptions = [
    { value: '', label: 'Select Size' },
    { value: '1', label: '1 Person' },
    { value: '2', label: '2 People' },
    { value: '3', label: '3 People' },
    { value: '4', label: '4 People' },
    { value: '5', label: '5 People' },
    { value: '6', label: '6+ People' },
  ]

  const floorPreferenceOptions = [
    { value: '', label: 'Any Floor' },
    { value: 'ground', label: 'Ground Floor' },
    { value: 'low', label: 'Lower Floors (1-2)' },
    { value: 'middle', label: 'Middle Floors (3-10)' },
    { value: 'high', label: 'High Floors (10+)' },
    { value: '1', label: '1st Floor' },
    { value: '2', label: '2nd Floor' },
    { value: '3', label: '3rd Floor' },
    { value: '4', label: '4th Floor' },
    { value: '5', label: '5th Floor' },
    { value: '6', label: '6th Floor' },
    { value: '7', label: '7th Floor' },
    { value: '8', label: '8th Floor' },
    { value: '9', label: '9th Floor' },
    { value: '10', label: '10th Floor' },
  ]

  // Success State
  if (submitStatus === 'success') {
    return (
      <div className="min-h-screen relative flex items-center justify-center p-4 overflow-hidden">
        {/* Animated Background */}
        <div className="absolute inset-0 bg-gradient-to-br from-indigo-50 via-indigo-100/50 to-emerald-50">
          {/* Decorative circles */}
          <div className="absolute top-20 right-10 w-72 h-72 bg-indigo-200/30 rounded-full blur-3xl animate-pulse" />
          <div className="absolute bottom-20 left-10 w-96 h-96 bg-emerald-200/30 rounded-full blur-3xl animate-pulse" style={{ animationDelay: '1s' }} />
          <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-80 h-80 bg-indigo-300/20 rounded-full blur-3xl" />
        </div>

        {/* Success Card */}
        <div className="relative z-10 max-w-md w-full bg-white/95 backdrop-blur-sm rounded-3xl shadow-2xl p-8 sm:p-10 text-center border border-white/50 animate-slide-up">
          {/* Animated Success Icon */}
          <div className="relative mb-6">
            <div className="w-24 h-24 bg-gradient-to-br from-indigo-400 to-indigo-600 rounded-full flex items-center justify-center mx-auto shadow-lg shadow-indigo-200/50 animate-bounce">
              <CheckCircle className="w-12 h-12 text-white" strokeWidth={2.5} />
            </div>
            {/* Ripple effect */}
            <div className="absolute inset-0 w-24 h-24 bg-indigo-400/30 rounded-full mx-auto animate-ping" style={{ animationDelay: '0.5s' }} />
          </div>

          {/* Title */}
          <h1 className="text-3xl sm:text-4xl font-bold text-slate-900 mb-4 bg-gradient-to-r from-indigo-600 to-emerald-600 bg-clip-text text-transparent">
            Submitted Successfully!
          </h1>

          {/* Message */}
          <p className="text-slate-600 mb-6 text-lg leading-relaxed">
            Thank you for your submission.{' '}
            {agentName ? (
              <span className="font-semibold text-indigo-600">{agentName}</span>
            ) : (
              'Your agent'
            )}{' '}
            will review your requirements and get back to you with matching properties soon.
          </p>

          {/* Info Card */}
          <div className="bg-gradient-to-br from-indigo-50 to-emerald-50 rounded-2xl p-6 border border-indigo-100/50">
            <div className="flex items-start gap-4">
              <div className="w-12 h-12 bg-indigo-100 rounded-xl flex items-center justify-center flex-shrink-0">
                <Users className="w-6 h-6 text-indigo-600" />
              </div>
              <div className="text-left flex-1">
                <h3 className="font-semibold text-slate-900 mb-1">What's Next?</h3>
                <p className="text-sm text-slate-600 leading-relaxed">
                  We'll find the best matches for your requirements. You'll be contacted shortly with property options!
                </p>
              </div>
            </div>
          </div>

          {/* Decorative elements */}
          <div className="mt-8 flex items-center justify-center gap-2">
            <div className="w-2 h-2 bg-indigo-400 rounded-full animate-pulse" />
            <div className="w-2 h-2 bg-indigo-400 rounded-full animate-pulse" style={{ animationDelay: '0.2s' }} />
            <div className="w-2 h-2 bg-indigo-400 rounded-full animate-pulse" style={{ animationDelay: '0.4s' }} />
          </div>
        </div>
      </div>
    )
  }

  // Error State (invalid link)
  if (submitStatus === 'error' && !agentId) {
    return (
      <div className="min-h-screen bg-gradient-to-br from-red-50 via-white to-orange-50 flex items-center justify-center p-4">
        <div className="max-w-md w-full bg-white rounded-3xl shadow-xl p-8 text-center">
          <div className="w-20 h-20 bg-red-100 rounded-full flex items-center justify-center mx-auto mb-6">
            <AlertCircle className="w-10 h-10 text-red-600" />
          </div>
          <h1 className="text-2xl font-bold text-slate-900 mb-3">Invalid Link</h1>
          <p className="text-slate-600 mb-6">{errorMessage}</p>
        </div>
      </div>
    )
  }

  return (
    <div className="min-h-screen bg-gradient-to-br from-indigo-50 via-white to-emerald-50">
      <Toaster />
      {/* Header */}
      <div className="bg-white border-b border-slate-200 sticky top-0 z-10">
        <div className="max-w-2xl mx-auto px-4 py-4 flex items-center gap-3">
          <div className="w-10 h-10 bg-indigo-600 rounded-xl flex items-center justify-center">
            <Users className="w-5 h-5 text-white" />
          </div>
          <div>
            <h1 className="font-bold text-slate-900">Tenant Requirement Form</h1>
            <p className="text-sm text-slate-500">Tell us what you're looking for</p>
          </div>
        </div>
      </div>

      {/* Form */}
      <div className="max-w-2xl mx-auto px-4 py-8">
        <form onSubmit={handleSubmit} className="bg-white rounded-2xl shadow-lg border border-slate-200 overflow-hidden">
          {/* Error Message */}
          {submitStatus === 'error' && errorMessage && (
            <div className="bg-red-50 border-b border-red-200 px-6 py-4 flex items-center gap-3">
              <AlertCircle className="w-5 h-5 text-red-600 flex-shrink-0" />
              <p className="text-red-700 text-sm">{errorMessage}</p>
            </div>
          )}

          <div className="p-6 space-y-6">
            {/* Personal Information */}
            <div>
              <h2 className="text-lg font-semibold text-slate-900 mb-4 flex items-center gap-2">
                <span className="w-6 h-6 bg-indigo-100 text-indigo-600 rounded-full flex items-center justify-center text-sm font-bold">1</span>
                Personal Information
              </h2>

              <div className="space-y-4">
                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Name *</label>
                  <Input
                    value={formData.name}
                    onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                    placeholder="Enter your full name"
                    required
                    className="h-12 bg-slate-50 border-slate-200"
                  />
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Phone *</label>
                    <Input
                      value={formData.phone}
                      onChange={(e) => setFormData({ ...formData, phone: e.target.value })}
                      placeholder="+91 98765 43210"
                      required
                      className="h-12 bg-slate-50 border-slate-200"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Occupation</label>
                    <Input
                      value={formData.occupation}
                      onChange={(e) => setFormData({ ...formData, occupation: e.target.value })}
                      placeholder="e.g., Software Engineer"
                      className="h-12 bg-slate-50 border-slate-200"
                    />
                  </div>
                </div>
              </div>
            </div>

            {/* Property Requirements */}
            <div className="pt-4 border-t border-slate-100">
              <h2 className="text-lg font-semibold text-slate-900 mb-4 flex items-center gap-2">
                <span className="w-6 h-6 bg-indigo-100 text-indigo-600 rounded-full flex items-center justify-center text-sm font-bold">2</span>
                Property Requirements
              </h2>

              <div className="space-y-4">
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">BHK Required *</label>
                    <CustomSelectStandard
                      value={String(formData.bhk_type)}
                      onChange={(val) => setFormData({ ...formData, bhk_type: parseInt(val) })}
                      options={bhkOptions}
                      placeholder="Select BHK"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Min Area (sqft)</label>
                    <Input
                      type="number"
                      value={formData.sft_min || ''}
                      onChange={(e) => setFormData({ ...formData, sft_min: parseInt(e.target.value) || 0 })}
                      placeholder="1000"
                      className="h-12 bg-slate-50 border-slate-200"
                    />
                  </div>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Min Budget (₹) *</label>
                    <Input
                      type="number"
                      value={formData.budget_min || ''}
                      onChange={(e) => setFormData({ ...formData, budget_min: parseInt(e.target.value) || 0 })}
                      placeholder="20000"
                      required
                      className="h-12 bg-slate-50 border-slate-200"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Max Budget (₹) *</label>
                    <Input
                      type="number"
                      value={formData.budget_max || ''}
                      onChange={(e) => setFormData({ ...formData, budget_max: parseInt(e.target.value) || 0 })}
                      placeholder="35000"
                      required
                      className="h-12 bg-slate-50 border-slate-200"
                    />
                  </div>
                </div>

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Preferred Locations</label>
                  <Input
                    value={formData.preferred_locations}
                    onChange={(e) => setFormData({ ...formData, preferred_locations: e.target.value })}
                    placeholder="e.g., Whitefield, Marathahalli, Sarjapur"
                    className="h-12 bg-slate-50 border-slate-200"
                  />
                  <p className="text-xs text-slate-500 mt-1">Separate multiple locations with commas</p>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Furnishing Preference</label>
                    <CustomSelectStandard
                      value={formData.furnishing_type}
                      onChange={(val) => setFormData({ ...formData, furnishing_type: val })}
                      options={furnishingOptions}
                      placeholder="Any"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Facing Preference</label>
                    <CustomSelectStandard
                      value={formData.facing}
                      onChange={(val) => setFormData({ ...formData, facing: val })}
                      options={facingOptions}
                      placeholder="Any"
                    />
                  </div>
                </div>

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Floor Preference</label>
                  <CustomSelectStandard
                    value={formData.preferred_floor}
                    onChange={(val) => setFormData({ ...formData, preferred_floor: val })}
                    options={floorPreferenceOptions}
                    placeholder="Any Floor"
                  />
                </div>
              </div>
            </div>

            {/* Additional Details */}
            <div className="pt-4 border-t border-slate-100">
              <h2 className="text-lg font-semibold text-slate-900 mb-4 flex items-center gap-2">
                <span className="w-6 h-6 bg-indigo-100 text-indigo-600 rounded-full flex items-center justify-center text-sm font-bold">3</span>
                Additional Details
              </h2>

              <div className="space-y-4">
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Tenant Type</label>
                    <CustomSelectStandard
                      value={formData.tenant_type}
                      onChange={(val) => setFormData({ ...formData, tenant_type: val })}
                      options={tenantTypeOptions}
                      placeholder="Select"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">
                      {formData.tenant_type === 'family' ? 'Family Size' : 'No. of People'}
                    </label>
                    <CustomSelectStandard
                      value={formData.family_size}
                      onChange={(val) => setFormData({ ...formData, family_size: val })}
                      options={familySizeOptions}
                      placeholder="Select"
                    />
                  </div>
                </div>

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Move-in Date</label>
                  <Input
                    type="date"
                    value={formData.move_in_date}
                    onChange={(e) => setFormData({ ...formData, move_in_date: e.target.value })}
                    className="h-12 bg-slate-50 border-slate-200"
                  />
                </div>

                <div className="flex items-center justify-between p-4 bg-slate-50 rounded-xl">
                  <div>
                    <p className="font-medium text-slate-900">Pet Friendly Required</p>
                    <p className="text-sm text-slate-500">Do you need a pet-friendly property?</p>
                  </div>
                  <button
                    type="button"
                    onClick={() => setFormData({ ...formData, pet_friendly: !formData.pet_friendly })}
                    className={`w-12 h-7 rounded-full transition-colors ${formData.pet_friendly ? 'bg-emerald-500' : 'bg-slate-300'}`}
                  >
                    <div className={`w-5 h-5 bg-white rounded-full shadow transition-transform ${formData.pet_friendly ? 'translate-x-6' : 'translate-x-1'}`} />
                  </button>
                </div>

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Additional Notes</label>
                  <textarea
                    value={formData.notes}
                    onChange={(e) => setFormData({ ...formData, notes: e.target.value })}
                    placeholder="Any specific requirements or preferences..."
                    rows={3}
                    className="w-full px-4 py-3 bg-slate-50 border border-slate-200 rounded-xl text-slate-900 placeholder:text-slate-400 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent resize-none"
                  />
                </div>
              </div>
            </div>
          </div>

          {/* Submit Button */}
          <div className="px-6 py-4 bg-slate-50 border-t border-slate-200">
            <Button
              type="submit"
              disabled={isSubmitting}
              className="w-full h-12 text-base bg-indigo-600 hover:bg-indigo-700 gap-2"
            >
              {isSubmitting ? (
                <>
                  <Loader2 className="w-5 h-5 animate-spin" />
                  Submitting...
                </>
              ) : (
                <>
                  <Building2 className="w-5 h-5" />
                  Submit Requirement
                </>
              )}
            </Button>
            <p className="text-xs text-center text-slate-500 mt-3">
              By submitting, you agree to be contacted about matching properties
            </p>
          </div>
        </form>
      </div>
    </div>
  )
}

