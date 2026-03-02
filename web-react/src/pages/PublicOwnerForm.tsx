import { useState, useEffect } from 'react'
import { useParams } from 'react-router-dom'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { CustomSelectStandard } from '@/components/ui/custom-select'
import { Loader2, CheckCircle, AlertCircle, Building2, Home } from 'lucide-react'
import { getFriendlyError } from '@/lib/error-utils'
import toast, { Toaster } from 'react-hot-toast'

const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL
const SUPABASE_ANON_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY

export function PublicOwnerForm() {
  const { agentId } = useParams<{ agentId: string }>()
  const [isSubmitting, setIsSubmitting] = useState(false)
  const [submitStatus, setSubmitStatus] = useState<'idle' | 'success' | 'error'>('idle')
  const [errorMessage, setErrorMessage] = useState('')
  const [agentName, setAgentName] = useState('')

  const [formData, setFormData] = useState({
    flat_no: '',
    bhk_type: 2,
    rent: 0,
    sft: 0,
    facing: '',
    location: '',
    community_name: '',
    furnishing_type: '',
    available: true,
    available_from: '',
    balconies: 0,
    owner_name: '',
    owner_contact: '',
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

    // Build the data to send - matching the format from PropertiesPage
    const dataToSend = {
      flat_no: formData.flat_no,
      bhk_type: formData.bhk_type,
      rent: formData.rent,
      sft: formData.sft,
      facing: formData.facing || null,
      location: formData.location,
      community_name: formData.community_name || null,
      furnishing_type: formData.furnishing_type || null,
      available: formData.available,
      available_from: formData.available_from || null,
      Balconies: formData.balconies,
      owner_name: formData.owner_name || null,
      phone: formData.owner_contact || null,
      notes: formData.notes || null,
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
          formType: 'owner',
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

  const facingOptions = [
    { value: '', label: 'Select Direction' },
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
    { value: '', label: 'Select Type' },
    { value: 'fully', label: 'Fully Furnished' },
    { value: 'semi', label: 'Semi Furnished' },
    { value: 'unfurnished', label: 'Unfurnished' },
  ]

  const balconyOptions = [
    { value: '0', label: 'No Balcony' },
    { value: '1', label: '1 Balcony' },
    { value: '2', label: '2 Balconies' },
    { value: '3', label: '3 Balconies' },
    { value: '4', label: '4 Balconies' },
    { value: '5', label: '5 Balconies' },
  ]

  // Success State
  if (submitStatus === 'success') {
    return (
      <div className="min-h-screen relative flex items-center justify-center p-4 overflow-hidden">
        {/* Animated Background */}
        <div className="absolute inset-0 bg-gradient-to-br from-emerald-50 via-emerald-100/50 to-indigo-50">
          {/* Decorative circles */}
          <div className="absolute top-20 left-10 w-72 h-72 bg-emerald-200/30 rounded-full blur-3xl animate-pulse" />
          <div className="absolute bottom-20 right-10 w-96 h-96 bg-indigo-200/30 rounded-full blur-3xl animate-pulse" style={{ animationDelay: '1s' }} />
          <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-80 h-80 bg-emerald-300/20 rounded-full blur-3xl" />
        </div>

        {/* Success Card */}
        <div className="relative z-10 max-w-md w-full bg-white/95 backdrop-blur-sm rounded-3xl shadow-2xl p-8 sm:p-10 text-center border border-white/50 animate-slide-up">
          {/* Animated Success Icon */}
          <div className="relative mb-6">
            <div className="w-24 h-24 bg-gradient-to-br from-emerald-400 to-emerald-600 rounded-full flex items-center justify-center mx-auto shadow-lg shadow-emerald-200/50 animate-bounce">
              <CheckCircle className="w-12 h-12 text-white" strokeWidth={2.5} />
            </div>
            {/* Ripple effect */}
            <div className="absolute inset-0 w-24 h-24 bg-emerald-400/30 rounded-full mx-auto animate-ping" style={{ animationDelay: '0.5s' }} />
          </div>

          {/* Title */}
          <h1 className="text-3xl sm:text-4xl font-bold text-slate-900 mb-4 bg-gradient-to-r from-emerald-600 to-indigo-600 bg-clip-text text-transparent">
            Property Listed Successfully!
          </h1>

          {/* Message */}
          <p className="text-slate-600 mb-6 text-lg leading-relaxed">
            Thank you for listing your property.{' '}
            {agentName ? (
              <span className="font-semibold text-emerald-600">{agentName}</span>
            ) : (
              'Your agent'
            )}{' '}
            will review your listing and start finding matching tenants.
          </p>

          {/* Info Card */}
          <div className="bg-gradient-to-br from-emerald-50 to-indigo-50 rounded-2xl p-6 border border-emerald-100/50">
            <div className="flex items-start gap-4">
              <div className="w-12 h-12 bg-emerald-100 rounded-xl flex items-center justify-center flex-shrink-0">
                <Building2 className="w-6 h-6 text-emerald-600" />
              </div>
              <div className="text-left flex-1">
                <h3 className="font-semibold text-slate-900 mb-1">What's Next?</h3>
                <p className="text-sm text-slate-600 leading-relaxed">
                  Your property is now visible to potential tenants. We'll notify you when there's a match!
                </p>
              </div>
            </div>
          </div>

          {/* Decorative elements */}
          <div className="mt-8 flex items-center justify-center gap-2">
            <div className="w-2 h-2 bg-emerald-400 rounded-full animate-pulse" />
            <div className="w-2 h-2 bg-emerald-400 rounded-full animate-pulse" style={{ animationDelay: '0.2s' }} />
            <div className="w-2 h-2 bg-emerald-400 rounded-full animate-pulse" style={{ animationDelay: '0.4s' }} />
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
    <div className="min-h-screen bg-gradient-to-br from-emerald-50 via-white to-indigo-50">
      <Toaster />
      {/* Header */}
      <div className="bg-white border-b border-slate-200 sticky top-0 z-10">
        <div className="max-w-2xl mx-auto px-4 py-4 flex items-center gap-3">
          <div className="w-10 h-10 bg-emerald-600 rounded-xl flex items-center justify-center">
            <Building2 className="w-5 h-5 text-white" />
          </div>
          <div>
            <h1 className="font-bold text-slate-900">Property Listing Form</h1>
            <p className="text-sm text-slate-500">List your property for rent</p>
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
            {/* Property Details */}
            <div>
              <h2 className="text-lg font-semibold text-slate-900 mb-4 flex items-center gap-2">
                <span className="w-6 h-6 bg-emerald-100 text-emerald-600 rounded-full flex items-center justify-center text-sm font-bold">1</span>
                Property Details
              </h2>

              <div className="space-y-4">
                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Flat/Unit Number *</label>
                  <Input
                    value={formData.flat_no}
                    onChange={(e) => setFormData({ ...formData, flat_no: e.target.value })}
                    placeholder="e.g., A-101, B-203"
                    required
                    className="h-12 bg-slate-50 border-slate-200"
                  />
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">BHK Type *</label>
                    <CustomSelectStandard
                      value={String(formData.bhk_type)}
                      onChange={(val) => setFormData({ ...formData, bhk_type: parseInt(val) })}
                      options={bhkOptions}
                      placeholder="Select BHK"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Monthly Rent (₹) *</label>
                    <Input
                      type="number"
                      value={formData.rent || ''}
                      onChange={(e) => setFormData({ ...formData, rent: parseInt(e.target.value) || 0 })}
                      placeholder="25000"
                      required
                      className="h-12 bg-slate-50 border-slate-200"
                    />
                  </div>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Area (sqft) *</label>
                    <Input
                      type="number"
                      value={formData.sft || ''}
                      onChange={(e) => setFormData({ ...formData, sft: parseInt(e.target.value) || 0 })}
                      placeholder="1200"
                      required
                      className="h-12 bg-slate-50 border-slate-200"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Balconies</label>
                    <CustomSelectStandard
                      value={String(formData.balconies)}
                      onChange={(val) => setFormData({ ...formData, balconies: parseInt(val) })}
                      options={balconyOptions}
                      placeholder="Select"
                    />
                  </div>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Facing</label>
                    <CustomSelectStandard
                      value={formData.facing}
                      onChange={(val) => setFormData({ ...formData, facing: val })}
                      options={facingOptions}
                      placeholder="Select"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Furnishing</label>
                    <CustomSelectStandard
                      value={formData.furnishing_type}
                      onChange={(val) => setFormData({ ...formData, furnishing_type: val })}
                      options={furnishingOptions}
                      placeholder="Select"
                    />
                  </div>
                </div>
              </div>
            </div>

            {/* Location Details */}
            <div className="pt-4 border-t border-slate-100">
              <h2 className="text-lg font-semibold text-slate-900 mb-4 flex items-center gap-2">
                <span className="w-6 h-6 bg-emerald-100 text-emerald-600 rounded-full flex items-center justify-center text-sm font-bold">2</span>
                Location Details
              </h2>

              <div className="space-y-4">
                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Location/Area *</label>
                  <Input
                    value={formData.location}
                    onChange={(e) => setFormData({ ...formData, location: e.target.value })}
                    placeholder="e.g., Whitefield, Koramangala"
                    required
                    className="h-12 bg-slate-50 border-slate-200"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Community/Apartment Name</label>
                  <Input
                    value={formData.community_name}
                    onChange={(e) => setFormData({ ...formData, community_name: e.target.value })}
                    placeholder="e.g., Prestige Lakeside Habitat"
                    className="h-12 bg-slate-50 border-slate-200"
                  />
                </div>

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Available From</label>
                  <Input
                    type="date"
                    value={formData.available_from}
                    onChange={(e) => setFormData({ ...formData, available_from: e.target.value })}
                    className="h-12 bg-slate-50 border-slate-200"
                  />
                </div>
              </div>
            </div>

            {/* Owner Details */}
            <div className="pt-4 border-t border-slate-100">
              <h2 className="text-lg font-semibold text-slate-900 mb-4 flex items-center gap-2">
                <span className="w-6 h-6 bg-emerald-100 text-emerald-600 rounded-full flex items-center justify-center text-sm font-bold">3</span>
                Owner Details
              </h2>

              <div className="space-y-4">
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Owner Name *</label>
                    <Input
                      value={formData.owner_name}
                      onChange={(e) => setFormData({ ...formData, owner_name: e.target.value })}
                      placeholder="Enter your name"
                      required
                      className="h-12 bg-slate-50 border-slate-200"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">Contact Number *</label>
                    <Input
                      value={formData.owner_contact}
                      onChange={(e) => setFormData({ ...formData, owner_contact: e.target.value })}
                      placeholder="+91 98765 43210"
                      required
                      className="h-12 bg-slate-50 border-slate-200"
                    />
                  </div>
                </div>

                <div className="flex items-center justify-between p-4 bg-slate-50 rounded-xl">
                  <div>
                    <p className="font-medium text-slate-900">Currently Available</p>
                    <p className="text-sm text-slate-500">Is the property ready for rent?</p>
                  </div>
                  <button
                    type="button"
                    onClick={() => setFormData({ ...formData, available: !formData.available })}
                    className={`w-12 h-7 rounded-full transition-colors ${formData.available ? 'bg-emerald-500' : 'bg-slate-300'}`}
                  >
                    <div className={`w-5 h-5 bg-white rounded-full shadow transition-transform ${formData.available ? 'translate-x-6' : 'translate-x-1'}`} />
                  </button>
                </div>

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Additional Notes</label>
                  <textarea
                    value={formData.notes}
                    onChange={(e) => setFormData({ ...formData, notes: e.target.value })}
                    placeholder="Any additional details about the property..."
                    rows={3}
                    className="w-full px-4 py-3 bg-slate-50 border border-slate-200 rounded-xl text-slate-900 placeholder:text-slate-400 focus:outline-none focus:ring-2 focus:ring-emerald-500 focus:border-transparent resize-none"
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
              className="w-full h-12 text-base bg-emerald-600 hover:bg-emerald-700 gap-2"
            >
              {isSubmitting ? (
                <>
                  <Loader2 className="w-5 h-5 animate-spin" />
                  Submitting...
                </>
              ) : (
                <>
                  <Home className="w-5 h-5" />
                  Add My Property
                </>
              )}
            </Button>
            <p className="text-xs text-center text-slate-500 mt-3">
              By submitting, you agree to be contacted about potential tenants
            </p>
          </div>
        </form>
      </div>
    </div>
  )
}

