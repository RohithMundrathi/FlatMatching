import { useEffect, useState } from 'react';
import { supabase } from '../utils/supabaseClient';

const LeadsPage = () => {
  const [leads, setLeads] = useState([]);

  useEffect(() => {
    const fetchLeads = async () => {
      const { data, error } = await supabase
        .from('leads')
        .select('id, name, contact, balconies, floor'); // Fetch new fields

      if (error) {
        console.error('Error fetching leads:', error);
      } else {
        setLeads(data);
      }
    };

    fetchLeads();
  }, []);

  return (
    <div>
      <h1>Leads</h1>
      <table>
        <thead>
          <tr>
            <th>ID</th>
            <th>Name</th>
            <th>Contact</th>
            <th>Balconies</th>
            <th>Floor</th>
          </tr>
        </thead>
        <tbody>
          {leads.map((lead) => (
            <tr key={lead.id}>
              <td>{lead.id}</td>
              <td>{lead.name}</td>
              <td>{lead.contact}</td>
              <td>{lead.balconies}</td>
              <td>{lead.floor}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
};

export default LeadsPage;