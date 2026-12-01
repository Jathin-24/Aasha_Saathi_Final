const PHONE = /^\+?[0-9][0-9 -]{1,17}$/;
export const validPhone = (v, min = 10) => PHONE.test(v ?? '') && v.replace(/\D/g, '').length >= min;

export function validateProfile(p) {
  const errors = [];
  if (!p.name?.trim()) errors.push('name');
  if (!p.language) errors.push('language');
  if (!validPhone(p.guardians?.[0])) errors.push('guardian1');
  if (!validPhone(p.guardians?.[1])) errors.push('guardian2');
  if (!validPhone(p.emergencyNumber, 3)) errors.push('emergencyNumber');
  if (!p.medicines?.length || p.medicines.some((m) => !m.name?.trim() || !/^([01]\d|2[0-3]):[0-5]\d$/.test(m.time))) errors.push('medicines');
  if (!p.consent) errors.push('consent');
  return errors;
}

export function sampleProfile(language = 'te') {
  return {
    name: 'Lakshmi (sample)', language, sample: true, consent: true,
    guardians: ['+91 00000 00001', '+91 00000 00002'], emergencyNumber: '112',
    medicines: [
      { id: 'm1', name: 'BP', category: 'Blood pressure', time: '08:00' },
      { id: 'm2', name: 'Sugar', category: 'Diabetes', time: '20:00' },
    ],
  };
}
