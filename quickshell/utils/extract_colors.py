#!/usr/bin/env python3
import sys
import json
from PIL import Image

def rgb_to_hex(rgb):
    return "#{:02x}{:02x}{:02x}".format(max(0, min(255, int(rgb[0]))),
                                       max(0, min(255, int(rgb[1]))),
                                       max(0, min(255, int(rgb[2]))))

def adjust_color(rgb, sat_factor, light_offset):
    # Simple RGB adjustment to simulate Neutral, Soft, Bright, Bold
    r, g, b = [x / 255.0 for x in rgb]
    # convert to grayscale for neutral saturation blend
    gray = 0.299 * r + 0.587 * g + 0.114 * b
    
    nr = gray + (r - gray) * sat_factor
    ng = gray + (g - gray) * sat_factor
    nb = gray + (b - gray) * sat_factor
    
    nr = max(0.1, min(0.95, nr + light_offset))
    ng = max(0.1, min(0.95, ng + light_offset))
    nb = max(0.1, min(0.95, nb + light_offset))
    
    return (int(nr * 255), int(ng * 255), int(nb * 255))

def extract(image_path):
    try:
        img = Image.open(image_path).convert("RGB")
        img.thumbnail((128, 128))
        colors = img.getcolors(maxcolors=16384)
        if not colors:
            raise Exception("No colors")
        
        # Sort by count descending, ignore very dark/black or very white pixels
        valid_colors = []
        for count, rgb in colors:
            r, g, b = rgb
            brightness = (r * 299 + g * 587 + b * 114) / 1000
            if 15 < brightness < 240:
                valid_colors.append((count, rgb))
        
        if not valid_colors:
            valid_colors = [(c, rgb) for c, rgb in colors]
            
        valid_colors.sort(key=lambda x: x[0], reverse=True)
        primary = valid_colors[0][1]
        secondary = valid_colors[min(1, len(valid_colors)-1)][1]
        tertiary = valid_colors[min(2, len(valid_colors)-1)][1]
        container = valid_colors[min(3, len(valid_colors)-1)][1]

        presets = {}
        for mode in ["neutral", "soft", "bright", "bold"]:
            if mode == "neutral":
                top = adjust_color(primary, 0.4, 0.25)
                bot = adjust_color(secondary, 0.35, 0.15)
            elif mode == "soft":
                top = adjust_color(primary, 0.2, 0.3)
                bot = adjust_color(secondary, 0.2, 0.2)
            elif mode == "bright":
                top = adjust_color(primary, 1.2, 0.35)
                bot = adjust_color(tertiary, 1.1, 0.25)
            else: # bold
                top = adjust_color(primary, 1.3, 0.05)
                bot = adjust_color(container, 1.2, 0.1)
                
            presets[mode] = {
                "top": rgb_to_hex(top),
                "bottom": rgb_to_hex(bot)
            }

        result = {
            "primary": rgb_to_hex(primary),
            "secondary": rgb_to_hex(secondary),
            "tertiary": rgb_to_hex(tertiary),
            "container": rgb_to_hex(container),
            "presets": presets
        }
        print(json.dumps(result))
    except Exception as e:
        # Fallback vibrant defaults
        fallback = {
            "primary": "#FFB77C",
            "secondary": "#E5BFA8",
            "tertiary": "#C9C991",
            "container": "#693C00",
            "presets": {
                "neutral": {"top": "#B0A8A0", "bottom": "#908880"},
                "soft": {"top": "#E0C8B0", "bottom": "#C0A890"},
                "bright": {"top": "#FFB77C", "bottom": "#E5BFA8"},
                "bold": {"top": "#FF9040", "bottom": "#D06020"}
            }
        }
        print(json.dumps(fallback))

if __name__ == "__main__":
    if len(sys.argv) > 1:
        extract(sys.argv[1])
    else:
        extract("")
