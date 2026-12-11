import { getCustomFields } from './preChat';

export function getStudentDefinitions(attributes, t) {
  const studentFields = [
    {
      key: 'student_id',
      type: 'text',
      label: t('INBOX_MGMT.PRE_CHAT_FORM.STUDENT_ID'),
    },
    {
      key: 'date_of_birth',
      type: 'date',
      label: t('INBOX_MGMT.PRE_CHAT_FORM.DATE_OF_BIRTH'),
    },
  ];
  return studentFields.map(({ key, type, label }) => {
    const matching = attributes.filter(
      attribute => attribute.attribute_key === key
    );
    if (
      matching.some(
        attribute =>
          attribute.attribute_model !== 'contact_attribute' ||
          attribute.attribute_display_type !== type
      )
    ) {
      throw new Error(
        t('INBOX_MGMT.PRE_CHAT_FORM.STUDENT_FIELD_CONFLICT', { key })
      );
    }
    return (
      matching[0] || {
        attribute_key: key,
        attribute_model: 'contact_attribute',
        attribute_display_type: type,
        attribute_display_name: label,
      }
    );
  });
}

export function addStudentFields(fields, definitions, t) {
  const missingFields = getCustomFields({
    standardFields: { pre_chat_fields: fields },
    customAttributes: definitions,
  });

  return [...fields, ...missingFields].map(field => {
    const definition = definitions.find(
      item => item.attribute_key === field.name
    );
    if (!definition) return field;
    if (
      field.field_type !== definition.attribute_model ||
      field.type !== definition.attribute_display_type
    ) {
      throw new Error(
        t('INBOX_MGMT.PRE_CHAT_FORM.STUDENT_FIELD_CONFLICT', {
          key: field.name,
        })
      );
    }
    return { ...field, enabled: true, required: true };
  });
}
