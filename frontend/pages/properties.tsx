import { useEffect, useState } from 'react';
import { supabase } from '../utils/supabaseClient';

const PropertiesPage = () => {
  const [properties, setProperties] = useState([]);

  useEffect(() => {
    const fetchProperties = async () => {
      const { data, error } = await supabase
        .from('properties')
        .select('id, name, location, balconies, floor, agent'); // Fetch new fields

      if (error) {
        console.error('Error fetching properties:', error);
      } else {
        setProperties(data);
      }
    };

    fetchProperties();
  }, []);

  return (
    <div>
      <h1>Properties</h1>
      <table>
        <thead>
          <tr>
            <th>ID</th>
            <th>Name</th>
            <th>Location</th>
            <th>Balconies</th>
            <th>Floor</th>
            <th>Agent</th> {/* New column */}
          </tr>
        </thead>
        <tbody>
          {properties.map((property) => (
            <tr key={property.id}>
              <td>{property.id}</td>
              <td>{property.name}</td>
              <td>{property.location}</td>
              <td>{property.balconies}</td>
              <td>{property.floor}</td>
              <td>{property.agent}</td> {/* New column */}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
};

export default PropertiesPage;