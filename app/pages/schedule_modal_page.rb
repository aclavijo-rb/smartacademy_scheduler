class ScheduleModalPage < ApplicationPage
  private attr_reader :data

  # Timeout constants
  SCRIPT_TIMEOUT_SECONDS = 180
  PAGE_LOAD_DELAY_MS = 2000
  MAX_PAGES_LIMIT = 26

  def initialize
    @data = []
    configure_timeouts
  end

  def fetch_all_lessions
    within_schedule { execute(extract_lessions) }
  end

  def schedule(lesson)
    within_schedule do
      execute(find_by_number_js(lesson.number))
      select_lesson(lesson.html_row_id)
      click_assign_button
    end

    within_assigner do
      execute assign_lesson_js(lesson)
    end
  end

  private

  def select_lesson(html_row_id)
    find_and_click "##{html_row_id}"
  end

  # click en el boton 'Asignar'
  def click_assign_button
    find_and_click "#BUTTON1"
  end

  # TODO: move this to capybara.rb
  def configure_timeouts
    Capybara.current_session.driver.browser.manage.timeouts.script_timeout = SCRIPT_TIMEOUT_SECONDS
  end

  def within_assigner(&block)
    within_frame(find("#gxp1_ifrm", wait: 3)) do
      yield
    end
  end

  def within_schedule(&block)
    within_frame(find("#gxp0_ifrm")) do
      yield
    end
  end

  def assign_lesson_js(lesson)
    office = lesson.quiz? ? "CENTRO INTERNACIONAL" : "BELLO"

    <<~JS
      (async () => {
        const CONFIG = {
          office: '#{office}',
          waitTime: 2000,
          maxRetries: 10,
          selectors: {
            officeSelect: '#vREGCONREG',
            confirmButton: 'input[value="Confirmar"], button[value="Confirmar"], input[title*="Confirmar"]'
          }
        };

        const waitForElement = (selector, retries = CONFIG.maxRetries) =>
          new Promise((resolve, reject) => {
            const attemptFind = (attempt) => {
              const element = document.querySelector(selector);
              element ? resolve(element)
                      : attempt < retries
                        ? setTimeout(() => attemptFind(attempt + 1), 200)
                        : reject(new Error(`Element ${selector} not found`));
            };
            attemptFind(0);
          });

        const triggerGeneXusEvents = (element) => {
          ['focus', 'change', 'blur'].forEach(eventType =>
            element.dispatchEvent(new Event(eventType, { bubbles: true }))
          );
        };

        const selectOffice = async () => {
          const select = await waitForElement(CONFIG.selectors.officeSelect);
          const targetOption = Array.from(select.options)
            .find(option => option.textContent.trim() === CONFIG.office);

          if (!targetOption) {
            throw new Error(`Oficina "${CONFIG.office}" no encontrada`);
          }

          targetOption.selected = true;
          triggerGeneXusEvents(select);
          console.log(`✓ Oficina "${CONFIG.office}" seleccionada`);
        };

        const confirmAssignment = async () => {
          await new Promise(resolve => setTimeout(resolve, CONFIG.waitTime));
          const button = await waitForElement(CONFIG.selectors.confirmButton);

          button.click();
          triggerGeneXusEvents(button);

          await new Promise(resolve => setTimeout(resolve, 1000));
          console.log('✓ Lesson asignada exitosamente');
        };

        try {
          console.log(`🚀 Asignando lesson a: ${CONFIG.office}`);
          await selectOffice();
          await confirmAssignment();
          return { success: true, office: CONFIG.office };
        } catch (error) {
          console.error('❌ Error en asignación:', error.message);
          return { success: false, error: error.message };
        }
      })();
    JS
  end

  def find_by_number_js(class_number)
    <<~JS
      (async () => {
        const MAPPINGS = { claseNo: 4 };
        const PAGE_LOAD_DELAY_MS = 2000;
        const MAX_PAGES = 27;

        // Buscar y hacer click en el row
        const findAndClick = () => {
          const rows = document.querySelectorAll('tr[id*="Grid1ContainerRow"]');

          for (const row of rows) {
            const cells = row.querySelectorAll('td');
            const num = parseInt(cells[MAPPINGS.claseNo]?.textContent?.trim());

            if (num === #{class_number}) {
              row.click();
              row.style.backgroundColor = '#ffeb3b'; // Visual feedback
              return true;
            }
          }
          return false;
        };

        // Buscar en página actual
        if (findAndClick()) return true;

        // Si no está, navegar páginas
        for (let i = 0; i < MAX_PAGES; i++) {
          const nextBtn = document.querySelector('.PagingButtonsNext');
          if (!nextBtn || nextBtn.disabled) break;

          nextBtn.click();
          await new Promise(r => setTimeout(r, PAGE_LOAD_DELAY_MS));

          if (findAndClick()) return true;
        }

        return false;
      })();
    JS
  end

  def extract_lessions
    <<~JS
      (async () => {
        const MAPPINGS = { nivel: 3, claseNo: 4, descripcion: 5, estado: 10 };

        const extractCurrentPage = (pageNum) =>#{' '}
          Array.from(document.querySelectorAll('tr[id*="Grid1ContainerRow"]'),#{' '}
                     (row, index) => extractRowData(row, index, pageNum));

        const hasNextPage = () => {
          const nextBtn = document.querySelector('.PagingButtonsNext');
          return nextBtn && !nextBtn.disabled;
        };

        const allData = [];
        let currentPage = 1;

        // Extraer todas las páginas
        do {
          const pageData = extractCurrentPage(currentPage);
          allData.push(...pageData);
          console.log(`Página ${currentPage}: ${pageData.length} filas`);

          if (hasNextPage()) {
            document.querySelector('.PagingButtonsNext').click();
            await new Promise(resolve => setTimeout(resolve, #{PAGE_LOAD_DELAY_MS})); // Esperar carga
            currentPage++;
          } else {
            break;
          }
        } while (currentPage <= #{MAX_PAGES_LIMIT}); // Límite de seguridad optimizado

        return allData;
      })();
    JS
  end
end
