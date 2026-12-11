// Push text per kind and language. The in-app list uses the apps' ARB
// strings; these are the same sentences, kept short for a phone's lock
// screen. Params are codes and names only (order code, shop name): never a
// phone number, address, notes or chat text.

export type Params = Record<string, unknown>;
type Lang = "en" | "or" | "hi";
type Text = { title: string; body: string };
type Template = (p: Params) => Record<Lang, Text>;

const s = (v: unknown) => (typeof v === "string" ? v : "");

const templates: Record<string, Template> = {
  new_request: (p) => ({
    en: { title: `New request ${s(p.order_code)}`, body: "Reply within the hour, or it closes." },
    or: { title: `ନୂଆ ଅନୁରୋଧ ${s(p.order_code)}`, body: "ଏକ ଘଣ୍ଟା ଭିତରେ ଉତ୍ତର ଦିଅନ୍ତୁ, ନଚେତ୍ ବନ୍ଦ ହେବ।" },
    hi: { title: `नया अनुरोध ${s(p.order_code)}`, body: "एक घंटे में जवाब दें, नहीं तो यह बंद हो जाएगा।" },
  }),
  request_accepted: (p) => ({
    en: { title: `${s(p.shop_name)} accepted your request`, body: `Order ${s(p.order_code)}. Open the app for the details.` },
    or: { title: `${s(p.shop_name)} ଆପଣଙ୍କ ଅନୁରୋଧ ଗ୍ରହଣ କଲେ`, body: `ଅର୍ଡର ${s(p.order_code)}। ବିବରଣୀ ପାଇଁ ଆପ୍ ଖୋଲନ୍ତୁ।` },
    hi: { title: `${s(p.shop_name)} ने आपका अनुरोध स्वीकार किया`, body: `ऑर्डर ${s(p.order_code)}। जानकारी के लिए ऐप खोलें।` },
  }),
  request_declined: (p) => ({
    en: { title: `${s(p.shop_name)} can’t take your request`, body: "See why, and find another shop." },
    or: { title: `${s(p.shop_name)} ଆପଣଙ୍କ ଅନୁରୋଧ ନେଇପାରିବେ ନାହିଁ`, body: "କାରଣ ଦେଖନ୍ତୁ, ଅନ୍ୟ ଦୋକାନ ଖୋଜନ୍ତୁ।" },
    hi: { title: `${s(p.shop_name)} आपका अनुरोध नहीं ले सकती`, body: "कारण देखें और दूसरी दुकान खोजें।" },
  }),
  request_expired: (p) => ({
    en: { title: `No reply from ${s(p.shop_name)}`, body: `Request ${s(p.order_code)} closed. Try another shop.` },
    or: { title: `${s(p.shop_name)}ରୁ ଉତ୍ତର ନାହିଁ`, body: `ଅନୁରୋଧ ${s(p.order_code)} ବନ୍ଦ ହେଲା। ଅନ୍ୟ ଦୋକାନ ଦେଖନ୍ତୁ।` },
    hi: { title: `${s(p.shop_name)} से जवाब नहीं`, body: `अनुरोध ${s(p.order_code)} बंद हो गया। दूसरी दुकान देखें।` },
  }),
  request_missed: (p) => ({
    en: { title: `Request ${s(p.order_code)} closed`, body: "It wasn’t answered in time." },
    or: { title: `ଅନୁରୋଧ ${s(p.order_code)} ବନ୍ଦ ହେଲା`, body: "ସମୟରେ ଉତ୍ତର ଦିଆଗଲା ନାହିଁ।" },
    hi: { title: `अनुरोध ${s(p.order_code)} बंद हुआ`, body: "समय पर जवाब नहीं दिया गया।" },
  }),
  request_cancelled: (p) => ({
    en: { title: `Request ${s(p.order_code)} cancelled`, body: "The customer cancelled it." },
    or: { title: `ଅନୁରୋଧ ${s(p.order_code)} ବାତିଲ୍`, body: "ଗ୍ରାହକ ବାତିଲ୍ କଲେ।" },
    hi: { title: `अनुरोध ${s(p.order_code)} रद्द`, body: "ग्राहक ने रद्द किया।" },
  }),
  order_cancelled_by_shop: (p) => ({
    en: { title: `${s(p.shop_name)} cancelled order ${s(p.order_code)}`, body: "Open the app to see why." },
    or: { title: `${s(p.shop_name)} ଅର୍ଡର ${s(p.order_code)} ବାତିଲ୍ କଲେ`, body: "କାରଣ ଦେଖିବାକୁ ଆପ୍ ଖୋଲନ୍ତୁ।" },
    hi: { title: `${s(p.shop_name)} ने ऑर्डर ${s(p.order_code)} रद्द किया`, body: "कारण देखने के लिए ऐप खोलें।" },
  }),
  items_received: (p) => ({
    en: { title: `${s(p.shop_name)} has your items`, body: `Order ${s(p.order_code)}. See the final amount in the app.` },
    or: { title: `${s(p.shop_name)} ଆପଣଙ୍କ ଜିନିଷ ପାଇଲେ`, body: `ଅର୍ଡର ${s(p.order_code)}। ଶେଷ ଦର ଆପ୍‌ରେ ଦେଖନ୍ତୁ।` },
    hi: { title: `${s(p.shop_name)} को आपका सामान मिल गया`, body: `ऑर्डर ${s(p.order_code)}। अंतिम रकम ऐप में देखें।` },
  }),
  order_ready: (p) => ({
    en: { title: `Order ${s(p.order_code)} is ready`, body: `Collect it from ${s(p.shop_name)}.` },
    or: { title: `ଅର୍ଡର ${s(p.order_code)} ପ୍ରସ୍ତୁତ`, body: `${s(p.shop_name)}ରୁ ନିଅନ୍ତୁ।` },
    hi: { title: `ऑर्डर ${s(p.order_code)} तैयार है`, body: `${s(p.shop_name)} से ले लें।` },
  }),
  approve_amount: (p) => ({
    en: { title: `Approve the final amount for ${s(p.order_code)}`, body: `${s(p.shop_name)} needs your OK before starting.` },
    or: { title: `${s(p.order_code)}ର ଶେଷ ଦର ଅନୁମୋଦନ କରନ୍ତୁ`, body: `କାମ ଆରମ୍ଭ ପୂର୍ବରୁ ${s(p.shop_name)} ଆପଣଙ୍କ ସମ୍ମତି ଚାହାନ୍ତି।` },
    hi: { title: `${s(p.order_code)} की अंतिम रकम मंज़ूर करें`, body: `काम शुरू करने से पहले ${s(p.shop_name)} को आपकी मंज़ूरी चाहिए।` },
  }),
  amount_approved: (p) => ({
    en: { title: `Amount approved for ${s(p.order_code)}`, body: "The customer approved. You can start." },
    or: { title: `${s(p.order_code)}ର ଦର ଅନୁମୋଦିତ`, body: "ଗ୍ରାହକ ସମ୍ମତି ଦେଲେ। କାମ ଆରମ୍ଭ କରନ୍ତୁ।" },
    hi: { title: `${s(p.order_code)} की रकम मंज़ूर`, body: "ग्राहक ने मंज़ूरी दी। काम शुरू करें।" },
  }),
  ready_date_revised: (p) => ({
    en: { title: `New ready date for ${s(p.order_code)}`, body: `${s(p.shop_name)} changed the date. Open the app to see why.` },
    or: { title: `${s(p.order_code)}ର ନୂଆ ପ୍ରସ୍ତୁତ ତାରିଖ`, body: `${s(p.shop_name)} ତାରିଖ ବଦଳାଇଲେ। କାରଣ ଦେଖିବାକୁ ଆପ୍ ଖୋଲନ୍ତୁ।` },
    hi: { title: `${s(p.order_code)} की नई तैयार तारीख`, body: `${s(p.shop_name)} ने तारीख बदली। कारण देखने के लिए ऐप खोलें।` },
  }),
  chat_message: (p) => {
    const from = s(p.shop_name) || s(p.customer_name);
    return {
      en: { title: `New message from ${from}`, body: "Open the chat to reply." },
      or: { title: `${from}ଙ୍କ ନୂଆ ମେସେଜ୍`, body: "ଉତ୍ତର ଦେବାକୁ ଚାଟ୍ ଖୋଲନ୍ତୁ।" },
      hi: { title: `${from} का नया संदेश`, body: "जवाब देने के लिए चैट खोलें।" },
    };
  },
};

const fallback: Template = () => ({
  en: { title: "Dwaartak", body: "You have an update. Open the app." },
  or: { title: "ଦ୍ୱାରତକ", body: "ଆପଣଙ୍କ ପାଇଁ ନୂଆ ଖବର। ଆପ୍ ଖୋଲନ୍ତୁ।" },
  hi: { title: "Dwaartak", body: "आपके लिए नई जानकारी। ऐप खोलें।" },
});

export function textFor(kind: string, params: Params, language: string): Text {
  const all = (templates[kind] ?? fallback)(params ?? {});
  const lang: Lang = language === "or" || language === "hi" ? language : "en";
  return all[lang];
}
