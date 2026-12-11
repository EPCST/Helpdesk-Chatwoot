import { mount } from '@vue/test-utils';
import { createStore } from 'vuex';
import { defaultConfig, plugin } from '@formkit/vue';
import { format } from 'date-fns';
import Form from '../Form.vue';

describe('student pre-chat form', () => {
  it('requires a student ID and a birthdate through today before submitting contact details', async () => {
    vi.stubGlobal('chatwootWebChannel', { preChatFormEnabled: true });
    const store = createStore({
      modules: {
        appConfig: {
          namespaced: true,
          getters: {
            getWidgetColor: () => '#0055aa',
            getIsUpdatingRoute: () => false,
          },
        },
        contacts: { namespaced: true, getters: { getCurrentUser: () => ({}) } },
        campaign: {
          namespaced: true,
          getters: { getActiveCampaign: () => ({}) },
        },
        conversation: {
          namespaced: true,
          getters: { getIsCreating: () => false },
        },
      },
    });
    const fields = [
      { name: 'student_id', type: 'text', label: 'Student ID' },
      { name: 'date_of_birth', type: 'date', label: 'Date of birth' },
    ].map(field => ({
      ...field,
      field_type: 'contact_attribute',
      required: true,
      enabled: true,
    }));
    const wrapper = mount(Form, {
      props: { options: { preChatFields: fields } },
      global: {
        plugins: [store, [plugin, defaultConfig()]],
        directives: { dompurifyHtml: {} },
      },
    });
    const form = wrapper.get('form');
    const date = wrapper.get('input[type="date"]');
    const today = format(new Date(), 'yyyy-MM-dd');
    expect(date.attributes('max')).toBe(today);
    await wrapper.get('textarea').setValue('I need help with enrollment.');
    await form.trigger('submit');
    await vi.waitFor(() =>
      expect(form.findAll('[data-invalid]').length).toBe(2)
    );
    expect(wrapper.emitted('submitPreChat')).toBeUndefined();

    await wrapper.get('input[name="student_id"]').setValue('001-A');
    await date.setValue('2999-01-01');
    await form.trigger('submit');
    await vi.waitFor(() =>
      expect(form.findAll('[data-invalid]').length).toBe(1)
    );
    expect(wrapper.emitted('submitPreChat')).toBeUndefined();

    await date.setValue(today);
    await form.trigger('submit');
    await vi.waitFor(() =>
      expect(wrapper.emitted('submitPreChat')).toEqual([
        [
          expect.objectContaining({
            message: 'I need help with enrollment.',
            contactCustomAttributes: {
              student_id: '001-A',
              date_of_birth: today,
            },
            conversationCustomAttributes: {},
          }),
        ],
      ])
    );
    wrapper.unmount();
  });

  afterEach(() => vi.unstubAllGlobals());
});
