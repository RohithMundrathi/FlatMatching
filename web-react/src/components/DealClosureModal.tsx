import { useState, useEffect } from 'react'
import { X, Calendar, DollarSign, Loader2, CheckCircle2, FileText } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { CustomSelectStandard } from '@/components/ui/custom-select'
import { useDeals } from '@/hooks/useDeals'
import { useAuth } from '@/contexts/auth-context'
import { supabase } from '@/lib/supabase'
import toast from 'react-hot-toast'
import { getFriendlyError } from '@/lib/error-utils'
import { InvoiceModal } from './InvoiceModal'

interface DealClosureModalProps {
  item: {
    id: string
    flat_no?: string
    name?: string
    bhk_type: number
    furnishing_type?: string | null
    location?: string
    preferred_locations?: string[] | null
    rent?: number
    sft?: number
    budget_max?: number
  }
  itemType: 'property' | 'tenant'
  onClose: () => void
  onSuccess: () => void
}

export function DealClosureModal({ item, itemType, onClose, onSuccess }: DealClosureModalProps) {
  const { createDeal } = useDeals()
  const { agentId } = useAuth()
  const [isSubmitting, setIsSubmitting] = useState(false)
  const [formData, setFormData] = useState({
    deal_status: 'closed' as 'closed' | 'not_closed',
    deal_closed_date: new Date().toISOString().split('T')[0],
    rent_amount: item.rent || item.budget_max || 0,
    showMonthSelector: false,
    selectedMonth: 'this_month' as 'last_month' | 'this_month',
  })

  const [isSuccess, setIsSuccess] = useState(false)
  const [agentGst, setAgentGst] = useState<any>(null)
  const [showInvoice, setShowInvoice] = useState(false)

  useEffect(() => {
    const fetchGst = async () => {
      if (!agentId) return

      try {
        const { data, error } = await supabase
          .from('agents')
          .select('metadata')
          .eq('id', agentId)
          .maybeSingle()

        if (error) {
          console.warn('Failed to fetch GST info:', error)
          return
        }

        if (data?.metadata?.gst_details) {
          setAgentGst(data.metadata.gst_details)
        }
      } catch (err) {
        console.error('GST metadata fetch error:', err)
      }
    }
    fetchGst()
  }, [agentId])

  useEffect(() => {
    if (formData.deal_status !== 'closed') {
      setFormData(prev => ({ ...prev, showMonthSelector: false }))
      return
    }

    const dealDate = new Date(formData.deal_closed_date)
    const today = new Date()
    const daysInMonth = new Date(dealDate.getFullYear(), dealDate.getMonth() + 1, 0).getDate()
    const isLast3Days = dealDate.getDate() > daysInMonth - 3
    const isNextMonth = today.getMonth() !== dealDate.getMonth()
    const isWithin3Days = today.getDate() <= 3

    setFormData(prev => ({
      ...prev,
      showMonthSelector: isLast3Days && isNextMonth && isWithin3Days
    }))
  }, [formData.deal_closed_date, formData.deal_status])

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    setIsSubmitting(true)

    try {
      const tableName = itemType === 'property' ? 'flats' : 'tenants'

      if (formData.deal_status === 'closed') {
        const dealDate = new Date(formData.deal_closed_date)
        let month, year

        if (formData.showMonthSelector && formData.selectedMonth === 'last_month') {
          month = dealDate.getMonth() === 0 ? 12 : dealDate.getMonth()
          year = dealDate.getMonth() === 0 ? dealDate.getFullYear() - 1 : dealDate.getFullYear()
        } else {
          month = dealDate.getMonth() + 1
          year = dealDate.getFullYear()
        }

        const dealLocation = item.location ||
          (item.preferred_locations && item.preferred_locations.length > 0
            ? item.preferred_locations[0]
            : 'Unknown')

        const confirmed = window.confirm(
          `This will close the deal and permanently delete this ${itemType === 'property' ? 'property' : 'tenant'} record. Continue?`
        )

        if (!confirmed) {
          setIsSubmitting(false)
          return
        }

        await createDeal({
          [itemType === 'property' ? 'property_id' : 'tenant_id']: item.id,
          tenant_name: itemType === 'tenant' ? (item.name || 'Tenant') : 'Renter',
          property_info: itemType === 'property' ? (item.flat_no || 'Property') : `${item.bhk_type} BHK @ ${item.location}`,
          bhk_type: `${item.bhk_type} BHK`,
          furnishing_type: (item.furnishing_type || 'unfurnished') as 'fully' | 'semi' | 'unfurnished',
          location: dealLocation,
          rent_amount: formData.rent_amount,
          property_size: item.sft || null,
          deal_status: formData.deal_status,
          deal_type: itemType === 'property' ? 'property_rented' : 'tenant_matched',
          deal_closed_date: formData.deal_closed_date,
          deal_month: month,
          deal_year: year,
        })

        const { error: deleteError } = await supabase
          .from(tableName)
          .delete()
          .eq('id', item.id)

        if (deleteError) throw deleteError

        toast.success('Deal closed successfully!', {
          icon: '✅',
          style: { background: '#10b981', color: '#fff' },
        })
      } else {
        const confirmed = window.confirm(
          `This will permanently delete this ${itemType === 'property' ? 'property' : 'tenant'} record. Continue?`
        )

        if (!confirmed) {
          setIsSubmitting(false)
          return
        }

        const { error: deleteError } = await supabase
          .from(tableName)
          .delete()
          .eq('id', item.id)

        if (deleteError) throw deleteError

        toast.success(`${itemType === 'property' ? 'Property' : 'Tenant'} deleted successfully!`, {
          icon: '✅',
          style: { background: '#10b981', color: '#fff' },
        })
      }

      // Re-fetch GST info right before showing success to ensure we have latest
      if (agentId) {
        const { data } = await supabase
          .from('agents')
          .select('metadata')
          .eq('id', agentId)
          .maybeSingle()
        if (data?.metadata?.gst_details) {
          setAgentGst(data.metadata.gst_details)
        }
      }

      setIsSuccess(true)
      onSuccess()

      if (formData.deal_status !== 'closed') {
        setTimeout(onClose, 2000) // Auto close after 2s if just a delete
      }
    } catch (error: any) {
      console.error('Error closing deal:', error)
      toast.error(getFriendlyError(error, 'Failed to update deal'))
    } finally {
      setIsSubmitting(false)
    }
  }

  return (
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center">
      <div className="absolute inset-0 bg-black/50" onClick={onClose} />
      <div className="relative w-full sm:max-w-lg bg-white rounded-t-3xl sm:rounded-2xl max-h-[90vh] overflow-y-auto">
        <div className="sticky top-0 bg-white border-b border-slate-200 px-4 sm:px-6 py-4 flex items-center justify-between z-10">
          <h2 className="text-lg font-bold text-slate-900">Mark Deal Status</h2>
          <button onClick={onClose} className="p-2 hover:bg-slate-100 rounded-lg">
            <X className="w-5 h-5 text-slate-500" />
          </button>
        </div>

        {isSuccess ? (
          <div className="p-8 text-center space-y-6">
            <div className="flex justify-center">
              <div className="w-20 h-20 bg-green-100 rounded-full flex items-center justify-center animate-in zoom-in duration-500">
                <CheckCircle2 className="w-10 h-10 text-green-600" />
              </div>
            </div>
            <div>
              <h3 className="text-2xl font-bold text-slate-900">Success!</h3>
              <p className="text-slate-500 mt-2">
                {formData.deal_status === 'closed'
                  ? 'The deal has been marked as closed and the records have been updated.'
                  : `The ${itemType === 'property' ? 'property' : 'tenant'} record has been deleted.`}
              </p>
            </div>

            <div className="flex flex-col gap-3 pt-4">
              {formData.deal_status === 'closed' && (
                <Button
                  onClick={() => setShowInvoice(true)}
                  className="h-12 bg-indigo-600 hover:bg-indigo-700 gap-2 text-base font-semibold shadow-lg shadow-indigo-200"
                >
                  <FileText className="w-5 h-5" />
                  Generate Invoice
                </Button>
              )}
              <Button
                variant="outline"
                onClick={onClose}
                className="h-12 border-slate-200 text-slate-600 hover:bg-slate-50"
              >
                Done
              </Button>
            </div>
          </div>
        ) : (
          <form onSubmit={handleSubmit} className="p-4 sm:p-6 space-y-5">
            <div className="p-4 bg-slate-50 rounded-xl">
              <p className="text-sm text-slate-500 mb-1">
                {itemType === 'property' ? 'Property' : 'Tenant'}
              </p>
              <p className="font-semibold text-slate-900">
                {itemType === 'property' ? item.flat_no : item.name}
              </p>
              <p className="text-sm text-slate-600 mt-1">
                {item.bhk_type} BHK • {item.location || (item.preferred_locations && item.preferred_locations.length > 0 ? item.preferred_locations[0] : 'N/A')}
              </p>
            </div>

            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Deal Status *</label>
              <CustomSelectStandard
                value={formData.deal_status}
                onChange={(val) => setFormData({ ...formData, deal_status: val as any })}
                options={[
                  { value: 'closed', label: 'Closed' },
                  { value: 'not_closed', label: 'Not Closed' },
                ]}
                placeholder="Select status"
              />
            </div>

            {formData.deal_status === 'closed' && (
              <>
                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2 flex items-center gap-2">
                    <Calendar className="w-4 h-4" />
                    Deal Closed Date *
                  </label>
                  <Input
                    type="date"
                    value={formData.deal_closed_date}
                    onChange={(e) => setFormData({ ...formData, deal_closed_date: e.target.value })}
                    required
                    className="h-12 bg-slate-50 border-slate-200"
                  />
                </div>

                {formData.showMonthSelector && (
                  <div className="p-4 bg-amber-50 rounded-xl border border-amber-200">
                    <label className="block text-sm font-semibold text-amber-900 mb-2">
                      Assign to Month
                    </label>
                    <p className="text-sm text-amber-700 mb-3">
                      This deal was closed in the last 3 days of the month. Which month should it count for?
                    </p>
                    <CustomSelectStandard
                      value={formData.selectedMonth}
                      onChange={(val) => setFormData({ ...formData, selectedMonth: val as any })}
                      options={[
                        { value: 'last_month', label: 'Last Month' },
                        { value: 'this_month', label: 'This Month' },
                      ]}
                      placeholder="Select month"
                    />
                  </div>
                )}

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2 flex items-center gap-2">
                    <DollarSign className="w-4 h-4" />
                    {itemType === 'property' ? 'Rent Amount' : 'Final Budget'} (₹) *
                  </label>
                  <div className="relative">
                    <span className="absolute left-3 top-1/2 -translate-y-1/2 text-slate-600 font-medium">₹</span>
                    <Input
                      type="number"
                      value={formData.rent_amount || ''}
                      onChange={(e) => setFormData({ ...formData, rent_amount: parseInt(e.target.value) || 0 })}
                      required
                      className="h-12 bg-slate-50 border-slate-200 pl-8"
                      placeholder="Enter amount"
                    />
                  </div>
                </div>
              </>
            )}

            <div className="pt-4 pb-safe">
              <Button
                type="submit"
                disabled={isSubmitting}
                className={`w-full h-12 text-base ${formData.deal_status === 'closed'
                  ? 'bg-indigo-600 hover:bg-indigo-700'
                  : 'bg-red-600 hover:bg-red-700'
                  }`}
              >
                {isSubmitting ? (
                  <Loader2 className="w-5 h-5 animate-spin" />
                ) : formData.deal_status === 'closed' ? (
                  'Mark as Closed'
                ) : (
                  'Delete Record'
                )}
              </Button>
            </div>
          </form>
        )}

        {showInvoice && (
          <InvoiceModal
            onClose={() => setShowInvoice(false)}
            agentGst={agentGst || {}}
            deal={{
              tenantName: itemType === 'tenant' ? (item.name || 'N/A') : 'Tenant',
              propertyInfo: itemType === 'property' ? (item.flat_no || 'N/A') : `${item.bhk_type} BHK @ ${item.location}`,
              rentAmount: formData.rent_amount,
              closedDate: formData.deal_closed_date
            }}
          />
        )}
      </div>
    </div>
  )
}
