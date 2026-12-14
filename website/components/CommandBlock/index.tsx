import { CopyButton } from "@/components/CopyButton";
import { body, caption, frame, header, line, prompt } from "./styles";

type CommandBlockProps = {
  caption: string;
  commands: string[];
};

export function CommandBlock({ caption: title, commands }: CommandBlockProps) {
  return (
    <figure className={frame}>
      <figcaption className={header}>
        <span className={caption}>{title}</span>
        <CopyButton text={commands.join("\n")} label={`Copy ${title.toLowerCase()} commands`} />
      </figcaption>
      <pre className={body} tabIndex={0}>
        <code>
          {commands.map((command) => (
            <span key={command} className={line}>
              <span className={prompt} aria-hidden="true">$</span>
              {command}
            </span>
          ))}
        </code>
      </pre>
    </figure>
  );
}
