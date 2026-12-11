import { flushPromises, shallowMount } from '@vue/test-utils';
import { createStore } from 'vuex';
import Settings from '../PreChatForm/Settings.vue';
import PreChatFields from '../PreChatForm/PreChatFields.vue';

const email = {
  name: 'emailAddress',
  type: 'email',
  field_type: 'standard',
  label: 'Email',
  placeholder: 'School email',
  enabled: true,
  required: false,
};
const existingStudentId = {
  id: 5,
  attribute_key: 'student_id',
  attribute_model: 'contact_attribute',
  attribute_display_name: 'School ID',
  attribute_display_type: 'text',
};

function mountSettings(attributes = []) {
  const createAttribute = vi.fn();
  const updateInbox = vi.fn();
  const store = createStore({
    getters: {
      'inboxes/getUIFlags': () => ({}),
      'attributes/getAttributes': () => attributes,
    },
    actions: {
      'attributes/create': createAttribute,
      'attributes/get': vi.fn(),
      'inboxes/updateInbox': updateInbox,
    },
  });
  const wrapper = shallowMount(Settings, {
    props: {
      inbox: {
        id: 19,
        pre_chat_form_enabled: false,
        pre_chat_form_options: {
          pre_chat_message: 'Welcome',
          pre_chat_fields: [email],
        },
      },
    },
    global: { plugins: [store], stubs: { Button: false } },
  });
  return { wrapper, updateInbox, createAttribute };
}

describe('student pre-chat settings', () => {
  it('prepares a form for the selected inbox and creates only missing contact attributes on save', async () => {
    const { wrapper, updateInbox, createAttribute } = mountSettings([
      existingStudentId,
    ]);
    const addFields = wrapper.get('button[type="button"]');
    await addFields.trigger('click');
    await addFields.trigger('click');
    const fields = wrapper.getComponent(PreChatFields).props('preChatFields');
    expect(fields).toEqual([
      email,
      expect.objectContaining({
        name: 'student_id',
        label: 'School ID',
        type: 'text',
        required: true,
        enabled: true,
        field_type: 'contact_attribute',
      }),
      expect.objectContaining({
        name: 'date_of_birth',
        type: 'date',
        required: true,
        enabled: true,
        field_type: 'contact_attribute',
      }),
    ]);
    expect(createAttribute).not.toHaveBeenCalled();
    expect(updateInbox).not.toHaveBeenCalled();

    await wrapper.get('form').trigger('submit');
    await flushPromises();
    expect(createAttribute).toHaveBeenCalledTimes(1);
    expect(createAttribute).toHaveBeenCalledWith(
      expect.anything(),
      expect.objectContaining({
        attribute_key: 'date_of_birth',
        attribute_model: 'contact_attribute',
        attribute_display_type: 'date',
      })
    );
    expect(updateInbox).toHaveBeenCalledWith(expect.anything(), {
      id: 19,
      formData: false,
      channel: {
        pre_chat_form_enabled: true,
        pre_chat_form_options: {
          pre_chat_message: 'Welcome',
          pre_chat_fields: fields,
        },
      },
    });
  });

  it('keeps the inbox disabled if setup fails and lets the admin retry', async () => {
    const { wrapper, createAttribute, updateInbox } = mountSettings([
      existingStudentId,
    ]);
    createAttribute.mockRejectedValueOnce(
      new Error('Could not create attribute')
    );
    await wrapper.get('button[type="button"]').trigger('click');
    await wrapper.get('form').trigger('submit');
    await flushPromises();
    expect(updateInbox).not.toHaveBeenCalled();
    await wrapper.get('form').trigger('submit');
    await flushPromises();
    expect(updateInbox).toHaveBeenCalledTimes(1);
  });

  it('preserves the existing form when a student key belongs to another attribute type', async () => {
    const { wrapper, createAttribute } = mountSettings([
      { ...existingStudentId, attribute_display_type: 'number' },
    ]);
    await wrapper.get('button[type="button"]').trigger('click');
    expect(wrapper.findComponent(PreChatFields).exists()).toBe(false);
    expect(createAttribute).not.toHaveBeenCalled();
  });
});
