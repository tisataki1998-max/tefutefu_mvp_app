import React, { useEffect, useRef, useState } from "react";
import { createRoot } from "react-dom/client";

const MAX_ELEMENTS = 50;
const MAX_IMAGES = 10;
const MAX_IMAGE_SIZE = 5 * 1024 * 1024;
const IMAGE_TYPES = ["image/jpeg", "image/png", "image/webp"];

function parseJson(value, fallback, description) {
  try {
    return JSON.parse(value || JSON.stringify(fallback));
  } catch (error) {
    console.error(`記録ページの${description}を読み込めません。`, error);
    throw error;
  }
}

function persistedElements(elements, existingImageCount) {
  return elements.map(({ id, uploadIndex, ...element }) => {
    if (uploadIndex !== undefined) {
      element.image_index = existingImageCount + uploadIndex;
    }
    return element;
  });
}

function formatRecordDate(date) {
  if (!date) return "日付を選択してください";
  const parsedDate = new Date(`${date}T00:00:00`);
  if (Number.isNaN(parsedDate.getTime())) return date;

  return new Intl.DateTimeFormat("ja-JP", {
    year: "numeric",
    month: "long",
    day: "numeric",
    weekday: "short"
  }).format(parsedDate);
}

function RecordPageEditor({ root, initialElements, existingImages }) {
  const form = root.closest("form");
  if (!form) throw new Error("記録ページの保存フォームが見つかりません。");
  const initialPaperStyle = root.dataset.paperStyle || "grid";
  const existingImageCount = existingImages.length;
  const dateField = form.querySelector("[data-record-date]");
  const editorJsonField = form.querySelector("[data-editor-json]");
  const bodyField = form.querySelector("[data-editor-body-fallback]");
  const fileInputEnabled = root.dataset.allowImages === "true";
  const [elements, setElements] = useState(() =>
    initialElements.map((element, index) => ({ ...element, id: `saved-${index}` }))
  );
  const [paperStyle, setPaperStyle] = useState(initialPaperStyle);
  const [selectedId, setSelectedId] = useState(null);
  const [recordDate, setRecordDate] = useState(dateField?.value || "");
  const [pendingImages, setPendingImages] = useState([]);
  const [status, setStatus] = useState("編集内容は保存時に反映されます");
  const nextId = useRef(0);
  const drag = useRef(null);
  const objectUrls = useRef([]);

  const selectedElement = elements.find((element) => element.id === selectedId);

  useEffect(() => {
    const updateDate = () => setRecordDate(dateField.value);
    const updatePaper = (event) => {
      if (event.target.name !== "record_page[paper_style]") return;
      setPaperStyle(event.target.value);
      setStatus("未保存の変更があります");
    };

    dateField?.addEventListener("change", updateDate);
    form.addEventListener("change", updatePaper);
    return () => {
      dateField?.removeEventListener("change", updateDate);
      form.removeEventListener("change", updatePaper);
    };
  }, [dateField, form]);

  useEffect(() => {
    bodyField.value = elements
      .filter((element) => element.type === "text")
      .map((element) => element.text)
      .join("\n");
  }, [bodyField, elements]);

  useEffect(() => {
    const updateCanvasFromBody = () => {
      const firstText = elements.find((element) => element.type === "text");
      if (firstText) {
        let updatedFirst = false;
        setElements(
          elements.map((element) => {
            if (element.type !== "text") return element;
            if (!updatedFirst) {
              updatedFirst = true;
              return { ...element, text: bodyField.value };
            }
            return { ...element, text: "" };
          })
        );
      } else if (bodyField.value && elements.length < MAX_ELEMENTS) {
        setElements([
          ...elements,
          {
            id: `new-${++nextId.current}`,
            type: "text",
            text: bodyField.value,
            x: 8,
            y: 10,
            width: 54,
            rotation: 0
          }
        ]);
      }
      setStatus("未保存の変更があります");
    };

    bodyField.addEventListener("input", updateCanvasFromBody);
    return () => bodyField.removeEventListener("input", updateCanvasFromBody);
  }, [bodyField, elements]);

  useEffect(() => {
    const saveToForm = () => {
      editorJsonField.value = JSON.stringify({
        elements: persistedElements(elements, existingImageCount)
      });
      bodyField.value = elements
        .filter((element) => element.type === "text")
        .map((element) => element.text)
        .join("\n");
      setStatus("保存中…");
    };

    form.addEventListener("submit", saveToForm);
    return () => form.removeEventListener("submit", saveToForm);
  }, [bodyField, editorJsonField, elements, existingImageCount, form]);

  useEffect(() => () => {
    objectUrls.current.forEach((url) => URL.revokeObjectURL(url));
  }, []);

  const updateElement = (id, attributes) => {
    setElements((current) =>
      current.map((element) => element.id === id ? { ...element, ...attributes } : element)
    );
    setStatus("未保存の変更があります");
  };

  const addElement = (type) => {
    if (elements.length >= MAX_ELEMENTS) {
      setStatus(`ページには${MAX_ELEMENTS}個まで配置できます`);
      return;
    }

    const offset = elements.length % 6;
    const element = {
      id: `new-${++nextId.current}`,
      type,
      x: 8 + offset * 6,
      y: 9 + offset * 5,
      width: type === "tape" ? 32 : type === "sticker" ? 20 : 54,
      rotation: 0
    };

    if (type === "text") element.text = "";
    if (type === "tape") element.variant = "pink";
    if (type === "sticker") element.label = "きょうのこと";

    setElements((current) => [...current, element]);
    setSelectedId(element.id);
    setStatus("未保存の変更があります");
  };

  const handleImageChange = (event) => {
    const files = Array.from(event.currentTarget.files || []);
    const invalidFile = files.find((file) =>
      !IMAGE_TYPES.includes(file.type) || file.size > MAX_IMAGE_SIZE
    );
    const clearPendingUploads = () => {
      objectUrls.current.forEach((url) => URL.revokeObjectURL(url));
      objectUrls.current = [];
      setPendingImages([]);
      setElements((current) =>
        current.filter((element) => element.uploadIndex === undefined)
      );
    };

    if (existingImageCount + files.length > MAX_IMAGES) {
      event.currentTarget.setCustomValidity(`写真は合計${MAX_IMAGES}枚までです。`);
      event.currentTarget.reportValidity();
      event.currentTarget.value = "";
      clearPendingUploads();
      return;
    }

    if (invalidFile) {
      event.currentTarget.setCustomValidity("JPEG、PNG、WebP形式で、1枚5MB以下の写真を選んでください。");
      event.currentTarget.reportValidity();
      event.currentTarget.value = "";
      clearPendingUploads();
      return;
    }

    event.currentTarget.setCustomValidity("");
    objectUrls.current.forEach((url) => URL.revokeObjectURL(url));
    objectUrls.current = files.map((file) => URL.createObjectURL(file));
    const pending = files.map((file, index) => ({
      file,
      index,
      url: objectUrls.current[index]
    }));

    setPendingImages(pending);
    setElements((current) => [
      ...current.filter((element) => element.uploadIndex === undefined),
      ...pending.map((image, index) => ({
        id: `upload-${index}`,
        type: "image",
        image_index: existingImageCount + index,
        uploadIndex: index,
        x: 12 + index * 4,
        y: 12 + index * 4,
        width: 36,
        rotation: 0
      }))
    ]);
    setStatus(files.length ? "未保存の変更があります" : "写真の選択を解除しました");
  };

  const moveElement = (event, element) => {
    const direction = {
      ArrowLeft: [-1, 0],
      ArrowRight: [1, 0],
      ArrowUp: [0, -1],
      ArrowDown: [0, 1]
    }[event.key];

    if (!direction) return;
    event.preventDefault();
    const step = event.shiftKey ? 5 : 1;
    updateElement(element.id, {
      x: Math.max(0, Math.min(100, element.x + direction[0] * step)),
      y: Math.max(0, Math.min(100, element.y + direction[1] * step))
    });
  };

  const startDrag = (event, element) => {
    const canvas = event.currentTarget.closest("[data-editor-canvas]");
    drag.current = {
      id: element.id,
      startX: event.clientX,
      startY: event.clientY,
      left: element.x,
      top: element.y,
      bounds: canvas.getBoundingClientRect()
    };
    event.currentTarget.setPointerCapture(event.pointerId);
    setSelectedId(element.id);
    event.preventDefault();
  };

  const moveDrag = (event) => {
    if (!drag.current) return;
    const { bounds, id, left, startX, startY, top } = drag.current;
    const x = Math.max(0, Math.min(100, left + ((event.clientX - startX) / bounds.width) * 100));
    const y = Math.max(0, Math.min(100, top + ((event.clientY - startY) / bounds.height) * 100));
    setElements((current) =>
      current.map((element) => element.id === id ? { ...element, x, y } : element)
    );
    setStatus("未保存の変更があります");
  };

  const removeSelected = () => {
    if (!selectedElement) return;
    if (selectedElement.type === "image") {
      setStatus("写真は記録から外せません。必要な場合は写真を選び直してください");
      return;
    }

    setElements((current) => current.filter((element) => element.id !== selectedId));
    setSelectedId(null);
    setStatus("未保存の変更があります");
  };

  const imageSource = (element) => {
    if (element.uploadIndex !== undefined) {
      return pendingImages[element.uploadIndex]?.url;
    }
    return existingImages.find((image) => image.index === element.image_index)?.url;
  };

  const renderElement = (element) => {
    const style = {
      left: `${element.x}%`,
      top: `${element.y}%`,
      width: `${element.width}%`,
      transform: `rotate(${element.rotation || 0}deg)`
    };
    const selected = element.id === selectedId;
    const dragHandle = (
      <button
        type="button"
        className="canvas-element__drag"
        aria-label={`${{ text: "文字", image: "写真", tape: "テープ", sticker: "シール" }[element.type]}を移動`}
        onKeyDown={(event) => moveElement(event, element)}
        onPointerDown={(event) => startDrag(event, element)}
        onPointerUp={() => { drag.current = null; }}
        onPointerCancel={() => { drag.current = null; }}
      >
        ⠿
      </button>
    );
    const className = [
      "canvas-element",
      `canvas-element--${element.type}`,
      element.type === "tape" ? `canvas-element--tape-${element.variant}` : "",
      selected ? "canvas-element--selected" : ""
    ].filter(Boolean).join(" ");

    return (
      <div
        key={element.id}
        className={className}
        data-editor-element={element.type}
        style={style}
        onClick={() => setSelectedId(element.id)}
      >
        {dragHandle}
        {element.type === "text" && (
          <textarea
            aria-label="ページの文字"
            value={element.text}
            onChange={(event) => updateElement(element.id, { text: event.target.value })}
          />
        )}
        {element.type === "sticker" && (
          <input
            aria-label="シールの文字"
            className="canvas-element__sticker-label"
            maxLength="40"
            value={element.label}
            onChange={(event) => updateElement(element.id, { label: event.target.value })}
          />
        )}
        {element.type === "image" && imageSource(element) && (
          <img src={imageSource(element)} alt="記録に追加した写真" />
        )}
      </div>
    );
  };

  return (
    <div className="record-editor__app">
      <header className="record-editor__header">
        <div>
          <p className="eyebrow">PAGE EDITOR</p>
          <p className="record-editor__date-label">{formatRecordDate(recordDate)}</p>
        </div>
        <div className="record-editor__save-state" role="status" aria-live="polite">
          <span className="record-editor__save-dot" aria-hidden="true" />
          {status}
        </div>
      </header>

      <div className="record-editor__layout">
        <div className="record-editor__workspace">
          <div className="record-editor__toolbar" role="toolbar" aria-label="ページ編集ツール">
            <button type="button" className="editor-tool" aria-pressed="true" onClick={() => setSelectedId(null)}>
              <span aria-hidden="true">⌖</span>選択
            </button>
            <button type="button" className="editor-tool" onClick={() => addElement("text")}>
              <span aria-hidden="true">T</span>文字
            </button>
            {fileInputEnabled && (
              <label className="editor-tool editor-tool--file">
                <span aria-hidden="true">▧</span>写真
                <input
                  type="file"
                  name="record_page[images][]"
                  accept="image/jpeg,image/png,image/webp"
                  multiple
                  onChange={handleImageChange}
                />
              </label>
            )}
            <button type="button" className="editor-tool" onClick={() => addElement("tape")}>
              <span aria-hidden="true">▰</span>テープ
            </button>
            <button type="button" className="editor-tool" onClick={() => addElement("sticker")}>
              <span aria-hidden="true">☆</span>シール
            </button>
            <button type="button" className="editor-tool editor-tool--remove" onClick={removeSelected}>
              <span aria-hidden="true">−</span>削除
            </button>
          </div>

          <section className="record-editor__canvas-column" aria-label="ページの編集">
            <div
              className={`record-editor__canvas record-editor__canvas--${paperStyle}`}
              data-editor-canvas
              role="group"
              aria-label="記録ページの編集キャンバス"
              onPointerMove={moveDrag}
            >
              {elements.map(renderElement)}
              {elements.length === 0 && (
                <p className="record-editor__canvas-empty">
                  ここから、今日のページをつくりましょう。
                </p>
              )}
            </div>
            <p className="record-page-form__hint">
              要素をドラッグして移動できます。移動ハンドルにフォーカスして矢印キーを押すと、キーボードでも調整できます。
            </p>
          </section>
        </div>

        <aside className="record-editor__element-settings" aria-label="選択要素の設定">
          <h2>選択中の要素</h2>
          {selectedElement ? (
            <>
              <label>
                幅
                <input
                  type="range"
                  min="5"
                  max="100"
                  value={selectedElement.width}
                  onChange={(event) => updateElement(selectedElement.id, { width: Number(event.target.value) })}
                />
                <output>{Math.round(selectedElement.width)}%</output>
              </label>
              <label>
                角度
                <input
                  type="range"
                  min="-180"
                  max="180"
                  value={selectedElement.rotation || 0}
                  onChange={(event) => updateElement(selectedElement.id, { rotation: Number(event.target.value) })}
                />
                <output>{Math.round(selectedElement.rotation || 0)}°</output>
              </label>
            </>
          ) : (
            <p>キャンバス上の要素を選ぶと、サイズや角度を調整できます。</p>
          )}
          <p className="record-editor__settings-hint">
            写真は開発環境でのみ追加できます。選んだ記録帳のページとして保存されます。
          </p>
        </aside>
      </div>

    </div>
  );
}

document.addEventListener("DOMContentLoaded", () => {
  document.querySelectorAll("[data-record-page-editor-root]").forEach((root) => {
    try {
      const initialElements = parseJson(root.dataset.initialElements, [], "配置");
      const existingImages = parseJson(root.dataset.images, [], "写真");
      if (!Array.isArray(initialElements) || !Array.isArray(existingImages)) {
        throw new TypeError("配置データまたは写真データの形式が正しくありません。");
      }
      createRoot(root).render(
        <RecordPageEditor
          root={root}
          initialElements={initialElements}
          existingImages={existingImages}
        />
      );
    } catch (error) {
      console.error("記録ページの編集画面を起動できません。", error);
      root.textContent = "ページ編集データを表示できませんでした。ページを再読み込みしてください。";
    }
  });
});
