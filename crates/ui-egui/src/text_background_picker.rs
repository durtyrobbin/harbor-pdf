//! Sample a visible page color without sending the click to the editing tools.

use craft_ui::capture::CaptureSlot;
use egui::{Context, Pos2, Ui};
use pdfcraft_engine::{AddedText, DocId};

use crate::canvas::DocView;

#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Target {
    NewText,
    Draft { page: usize, index: Option<usize> },
    Selected { page: usize, index: usize },
}

#[derive(Default)]
pub(crate) struct Picker {
    target: Option<(DocId, Target)>,
    shown: bool,
    // Ignore the click on the pipette itself, including a discarded egui pass.
    armed_frame: u64,
    pending: Option<Sample>,
}

struct Sample {
    slot: CaptureSlot,
    point: Pos2,
    deadline: f64,
}

const MAX_CAPTURE_BYTES: usize = 128 * 1024 * 1024;

impl Picker {
    pub(crate) fn begin(&mut self) {
        self.shown = false;
    }

    pub(crate) fn cancel(&mut self) {
        self.target = None;
        self.pending = None;
    }

    pub(crate) fn active(&self) -> bool {
        self.target.is_some()
    }

    pub(crate) fn controls(&mut self, ui: &mut Ui, doc: DocId, target: Target, style: &mut AddedText) {
        self.shown = true;
        let target = (doc, target);
        if self.target.is_some_and(|armed| armed != target) {
            self.cancel();
        }
        if let Some(sample) = &self.pending {
            if let Some(result) = sample.slot.take() {
                if let Some(rgb) = result.ok().and_then(|image| pixel(&image, sample.point)) {
                    style.background = Some(rgb);
                }
                self.cancel();
            } else if ui.input(|i| i.time >= sample.deadline) {
                self.cancel();
            }
        }
        ui.horizontal(|ui| {
            let mut solid = style.background.is_some();
            if ui.add(crate::widgets::checkbox(&mut solid, tl!("Opaque background"))).changed() {
                style.background = solid.then_some([1.0; 3]);
                self.cancel();
            }
            let mut rgb = style.background.unwrap_or([1.0; 3]).map(|v| (v * 255.0).round() as u8);
            let swatch = ui.color_edit_button_srgb(&mut rgb).on_hover_text(tl!("Text background color"));
            swatch.clone().accessible_name(tl!("Text background color"));
            if swatch.changed() {
                style.background = Some(rgb.map(|c| f64::from(c) / 255.0));
                self.cancel();
            }
            if crate::icons::button(ui, "pipette", 26.0, self.active(), tl!("Pick text background from page")).clicked() {
                if self.active() {
                    self.cancel();
                } else {
                    self.target = Some(target);
                    self.armed_frame = ui.ctx().cumulative_frame_nr();
                }
            }
        });
        if self.active() {
            ui.label(tl!("Click a color on the page. Esc cancels."));
        }
    }

    pub(crate) fn after_panel(&mut self, can_sample: bool) {
        if !self.shown || !can_sample {
            self.cancel();
        }
    }

    pub(crate) fn sample_page(&mut self, ctx: &Context, view: &DocView) {
        let Some((doc, _)) = self.target else { return };
        if view.id != doc || self.pending.is_some() || self.armed_frame == ctx.cumulative_frame_nr() || ctx.will_discard() {
            return;
        }
        let (pos, viewport, now) = ctx.input(|i| (i.pointer.interact_pos(), i.viewport_rect(), i.time));
        let Some(pos) = pos.filter(|p| view.sampleable_page_at(ctx, *p)) else {
            return;
        };
        ctx.set_cursor_icon(egui::CursorIcon::Crosshair);
        if !ctx.input(|i| i.pointer.primary_clicked()) {
            return;
        }
        let scale = ctx.pixels_per_point();
        let size = viewport.size() * scale;
        if size.x.ceil() * size.y.ceil() * 4.0 > MAX_CAPTURE_BYTES as f32 {
            self.cancel();
            return;
        }
        let point = Pos2::new(pos.x * scale, pos.y * scale);
        let (slot, callback) = CaptureSlot::new(ctx, ctx.viewport_id(), MAX_CAPTURE_BYTES);
        self.pending = Some(Sample { slot, point, deadline: now + 2.0 });
        ctx.send_viewport_cmd(egui::ViewportCommand::Screenshot(callback));
        ctx.request_repaint_after(std::time::Duration::from_secs(2));
    }
}

fn pixel(image: &egui::ColorImage, point: Pos2) -> Option<[f64; 3]> {
    let [width, height] = image.size;
    if !(point.x >= 0.0 && point.y >= 0.0 && point.x < width as f32 && point.y < height as f32) {
        return None;
    }
    let index = (point.y as usize).checked_mul(width)?.checked_add(point.x as usize)?;
    let [r, g, b, _] = image.pixels.get(index)?.to_srgba_unmultiplied();
    Some([r, g, b].map(|c| f64::from(c) / 255.0))
}
