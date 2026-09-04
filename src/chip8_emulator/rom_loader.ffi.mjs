import { BitArray } from "../gleam.mjs";

export async function readRomFile(elementId, onSuccess, onError) {
  try {
    const input = document.getElementById(elementId);

    if (!(input instanceof HTMLInputElement)) {
      throw new Error(`File input "${elementId}" was not found`);
    }

    const file = input.files?.[0];

    if (!file) {
      throw new Error("No ROM file was selected");
    }

    const buffer = await file.arrayBuffer();
    const bytes = new Uint8Array(buffer);

    onSuccess(file.name, new BitArray(bytes));
  } catch (error) {
    onError(error instanceof Error ? error.message : String(error));
  }
}
