autoload -Uz add-zsh-hook

# プラグイン専用の起動引数がある場合のみ, fd 3 から変数を初期化する.
if [[ "$1" == --yazi-context ]]; then
    if ! () {
        emulate -L zsh

        local payload=''
        {
            # payload の末尾は NUL のため, 末尾の改行が失われる問題は起こらない.
            payload=$(< /dev/fd/3) || return 1
        } always {
            exec 3<&-
        }

        local -a fields=("${(@0)payload}")

        local selected=${fields[3]} yanked=${fields[4]}
        local -i max_digits=5

        # s と y の要素数が 5 桁以下の非負整数であり,
        # 最後のフィールドが空であることを検証する.
        [[ "$selected" == <-> && ${#selected} -le $max_digits &&
           "$yanked" == <-> && ${#yanked} -le $max_digits && -z "${fields[-1]}" ]] || return 1

        # フィールド数が正しいかを検証する.
        #
        # フィールドの順序: h H #s #y s d S D y Y
        # ヘッダー4個 + 選択数 * 4 + ヤンク数 * 2 + 終端1個.
        local -i ns=$(( 10#$selected )) ny=$(( 10#$yanked ))
        (( ${#fields} == 5 + 4 * ns + 2 * ny )) || return 1

        # 継承した export 属性や既存の型を消してから,
        # 通常のグローバル変数として初期化する.
        builtin unset h H s d S D y Y || return 1
        builtin typeset -g h="${fields[1]}" H="${fields[2]}" || return 1  # shuck: ignore=C001

        # Lua 側と同じ順序で, ヘッダー直後から各配列を復元する.
        typeset -ga s d S D y Y  # shuck: ignore=C001
        local key
        local -i start=5 count
        for key in s d S D y Y; do
            count=$ns
            [[ $key == [yY] ]] && count=$ny
            builtin set -A "$key" "${(@)fields[start,start+count-1]}" || return 1
            (( start += count ))
        done
    }; then
        print -ru2 -- 'Zsh in Yazi: Invalid context payload.'
        builtin exit 125
    fi

    builtin set --

    # 最初のプロンプトの前に一度だけコンテキストを表示する.
    __yazi_show_context() {
        emulate -L zsh
        add-zsh-hook -d precmd __yazi_show_context

        # 端末への出力に備えて ZLE の表示を無効化する.
        # 初回の precmd では ZLE が非アクティブの場合があるため, 失敗を許容する.
        zle -I || :

        print -ru2 -- $'\n===== Yazi Variables [h/s/d/y/H/S/D/Y] ====='

        # (D) でパスを短縮し, (V) で制御文字を可視化し無害化する.
        [[ -n $h ]] && print -ru2 -- "\$h=${(DV)h}"

        # 配列は先頭と末尾を表示する.
        local key
        local -i last
        for key in s y; do
            last=${#${(P)key}}
            (( last )) || continue
            # s の唯一の要素が h と同じ場合は, 重複表示を省略する.
            if ! [[ "$key" == s && $last -eq 1 && "$h" == "${s[1]}" ]]; then
                print -ru2 -- "\$${key}[1]=${(DV)${(P)key}[1]}"
            fi
            (( last > 1 )) && print -ru2 -- "\$${key}[$last]=${(DV)${(P)key}[last]}"
        done
        unfunction __yazi_show_context
    }
    add-zsh-hook precmd __yazi_show_context
elif [[ ${ZSH_IN_YAZI-} == "$YAZI_ID" ]]; then
    return
fi

# 同じ Yazi の子シェルでは終了フックを再登録しない.
export ZSH_IN_YAZI=$YAZI_ID

typeset -g __yazi_initial_cwd=$PWD
__yazi_sync_cwd() {
    if [[ $PWD != "$__yazi_initial_cwd" ]]; then
        command ya emit-to "$ZSH_IN_YAZI" cd --raw "$PWD"
    fi
}
add-zsh-hook zshexit __yazi_sync_cwd
